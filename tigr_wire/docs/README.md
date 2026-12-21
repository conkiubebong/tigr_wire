# tigr_wire documentation

1. [Canonical JSON](#canonical-json)
2. [Frames](#frames)
3. [Envelopes and sessions](#envelopes-and-sessions)
4. [Transports](#transports)
5. [Known limits](#known-limits)

## Canonical JSON

```tigr
from tigr_wire import JResult, JBytes, decode_text, canonical_bytes, bytes_text

def main() -> None:
    r: JResult = decode_text('{"b":1,"a":"Vi\\u1ec7t"}')
    if not r.err.ok():
        print(r.err.text())          # e.g. MALFORMED/json.duplicate_key
        return
    c: JBytes = canonical_bytes(r.val)
    print(bytes_text(c.data))        # {"a":"Việt","b":1}

main()
```

Decoding is strict: invalid UTF-8 (`json.utf8`), duplicate keys at any depth (`json.duplicate_key`),
bytes after the value (`json.trailing`), depth over 32 (`json.depth`), more than 4096 elements
(`json.collection`), `null` (`json.null`), integers outside +-(2^53-1) (`int.range`), `-0`
(`int.negative_zero`) and non-finite floats (`float.nonfinite`) are all `MALFORMED`.

`canonical_bytes` sorts keys by raw UTF-8 bytes, writes no whitespace, escapes only `"` `\` and
U+0000-U+001F (`\b \f \n \r \t`, otherwise `\u00xx` lowercase), leaves `/` and non-ASCII raw, and
refuses floats (`MALFORMED/canonical.float`). `encode_bytes` is the same writer with floats allowed.

Digests (needs tigr_sha256):

```tigr
from tigr_wire import JResult, decode_text
from tigr_wire.digest import DigestResult, canonical_digest_without

def main() -> None:
    m: JResult = decode_text('{"schema":"tann.model.manifest/1","manifest_digest":"x","model_id":"m"}')
    drop: list[str] = ["manifest_digest"]
    d: DigestResult = canonical_digest_without(m.val, drop)
    print(d.hex)

main()
```

## Frames

`frame := u32 big-endian length || payload`. `check_length` rejects 0 (`frame.empty`) and anything
above the limit (`frame.too_large`); the limit is the negotiated value, never above 4 MiB.
`FrameDecoder` checks the length on the 4th header byte, before it creates the payload buffer.

```tigr
from tigr_wire import FrameDecoder, FD_ERROR, unhex, DEFAULT_MAX_FRAME

def main() -> None:
    d: FrameDecoder = FrameDecoder(DEFAULT_MAX_FRAME)
    h: list[u8] = unhex("ffffffff")
    if d.feed(h, 0, 4) == FD_ERROR:
        print(d.err.text(), len(d.payload))   # MALFORMED/frame.too_large 0

main()
```

## Envelopes and sessions

`parse_envelope(payload, session)` runs the contract order: JSON, envelope shape (closed, required
fields, types), version (`UNSUPPORTED/protocol.major`), session and role (`PERMISSION/role`,
`PERMISSION/session.mismatch`, `LEASE_STALE/boot.changed`), lease fields for task kinds, then the body
rules of each kind. The peer's role comes from `Session`, which the transport authenticated; nothing
in a message can change it.

`negotiate_hello(hello_body)` picks the highest common version of the worker's
`protocol_min..protocol_max` and this implementation (1.0).

## Transports

- `tigr_wire.tcp`: `send_envelope`, `recv_frame`, `recv_envelope`, `peer_is_loopback` over a tigr_net
  `Conn`. Unauthenticated: only for `dev_loopback`.
- `tigr_wire.tlsx`: the same over a tigr_tls `TlsConn` with client certificates; `pin_matches` binds
  the peer to the certificate pin recorded at enrollment. windows-x64 only (tigr_tls).

One deadline covers a whole frame, so a peer that sends slowly cannot extend it. A partial frame is
never parsed; every frame-level failure asks the caller to close the connection.

## Strict JSON builders

Use `jv_push_take(array, source)` and `jv_set_take(object, key, source)` to move the
last item from a nonempty `list[JVal]` into a container. `jv_set_take` replaces an
existing member in place. Both functions consume one item, leaving earlier items
in `source` available to its owner.

```tigr
from tigr_wire import JVal, jv_obj, jv_int, jv_set_take

obj: JVal = jv_obj()
source: list[JVal] = [jv_int(42)]
jv_set_take(obj, "count", source)
```

The legacy `jv_set` and `jv_push` share a caller-owned node with the destination.
Callers that rely on that aliasing can keep using the default ownership mode.
Strict mode rejects those functions because the parameter is borrowed (E0403).

`jv_get_copy` and `jv_without_copy` return independent trees. Filtering removes
only the named root members. Copies keep member order and raise `ValueError`
when a subtree exceeds the codec's depth or collection limit. To read a field
without copying, obtain its index with `jv_find` and read `obj.items[index]`
in place. `jv_get` and the shallow `jv_without` keep their aliasing behavior in
default builds.

## Known limits

- The legacy envelope fixture path uses aliasing accessors and moves an error
  out of its decoded result. Run that suite with default ownership checking.
- A `list[u8]` payload costs about 8 bytes of memory per byte on DaoMai 0.2.36, so a 4 MiB frame
  peaks near 35-50 MB.
- `CONTEXT_GET` and `CONTEXT_REPLY` bodies only get the generic checks: the contract names no fields.
