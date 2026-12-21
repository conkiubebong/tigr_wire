# tigr_wire

The TANN v1 control-plane wire format for Tigr (contract set 1.0.0, `TigrAI/contracts/v1`):

- strict, bounded JSON decoding with the contract's `MALFORMED` details;
- canonical JSON for digests (`manifest_digest`, `idempotency_digest`, `snapshot_digest`);
- u32 big-endian length-prefixed frames, 1 MiB default and 4 MiB hard cap, checked before allocation;
- the closed Envelope, version negotiation, session identity and role checks;
- frame transports over tigr_net TCP (dev loopback) and tigr_tls mutual TLS.

The core (`import tigr_wire`) is pure Tigr with no dependencies.

## Install

Not released yet. Use the checkout: `daomai run --path <tigr_wire checkout> your.tg`.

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
