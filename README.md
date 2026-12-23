# tigr_wire

The TANN v1 control-plane wire format for Tigr (contract set 1.0.0, `TigrAI/contracts/v1`):

- strict, bounded JSON decoding with the contract's `MALFORMED` details;
- canonical JSON for digests (`manifest_digest`, `idempotency_digest`, `snapshot_digest`);
- u32 big-endian length-prefixed frames, 1 MiB default and 4 MiB hard cap, checked before allocation;
- the closed Envelope, version negotiation, session identity and role checks;
- frame transports over tigr_net TCP (dev loopback) and tigr_tls mutual TLS.

The core (`import tigr_wire`) is pure Tigr with no dependencies.

## Install

`daomai install tigr_wire-0.1.0` (installs `tigr_sha256` with it). The TCP and TLS transports also
need `tigr_net` and `tigr_tls` installed.

## Quick start

```tigr
from tigr_wire import JResult, JBytes, decode_text, canonical_bytes, bytes_text

def main() -> None:
    r: JResult = decode_text('{"z":1,"a":[true,"/"]}')
    c: JBytes = canonical_bytes(r.val)
    print(bytes_text(c.data))     # {"a":[true,"/"],"z":1}

main()
```

See [tigr_wire/docs](tigr_wire/docs/README.md).

## Tests

`powershell -NoProfile -ExecutionPolicy Bypass -File tests\run_tests.ps1 -Daomai <daomai.exe>`

Verified on windows-x64 (DaoMai 0.2.36): `daomai run` and native. The core builds for android-arm64
and android-armv7; nothing has run on ARM.

To run the strict JSON builder tests from this checkout (DaoMai 0.2.36):

```powershell
$runtime = Split-Path (Get-Command daomai).Source
$paths = @('--path', '.', '--path', $runtime)
daomai run --strict --no-cache @paths tests/test_json.tg
New-Item -ItemType Directory -Force work/builder-strict | Out-Null
daomai build --strict --no-cache @paths tests/test_json.tg --target windows-x64 -o work/builder-strict/json.exe
./work/builder-strict/json.exe
daomai build --strict --no-cache @paths tests/test_json.tg --target linux-x64 -o work/builder-strict/json-linux
```

Run `work/builder-strict/json-linux` from the checkout on a Linux x64 host. The
[strict builder API](tigr_wire/docs/README.md#strict-json-builders) documents moves
and snapshots alongside the legacy aliasing helpers.

## License

Licensed under either of the MIT License ([tigr_wire/LICENSE-MIT](tigr_wire/LICENSE-MIT)) or the Apache License, Version 2.0 ([tigr_wire/LICENSE-APACHE](tigr_wire/LICENSE-APACHE)), at your option (MIT OR Apache-2.0).
