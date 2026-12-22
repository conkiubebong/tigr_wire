# Module map

Distribution `tigr_wire`. Original code (MIT OR Apache-2.0, see LICENSE-MIT and LICENSE-APACHE); no upstream port. The wire rules it
implements are the TANN contract set 1.0.0 (`TigrAI/contracts/v1/common.md` sections 1, 4, 5, 6 and
`wire.md` sections 1 and 2). User documentation is in [docs/](docs/README.md).

## Source ownership

| Import | Source | Imports outside the package |
| --- | --- | --- |
| `tigr_wire` (core) | `__init__.tg`, `errors.tg`, `json.tg`, `frame.tg`, `envelope.tg` | none |
| `tigr_wire.digest` | `digest.tg` | `sha2` (tigr_sha256) |
| `tigr_wire.tcp` | `tcp.tg` | `tigr_net` |
| `tigr_wire.tlsx` | `tlsx.tg` | `tigr_net`, `tls_net` (tigr_tls), `sha2` |

## Capabilities

| Capability | Public API |
| --- | --- |
| Strict bounded JSON decoding with contract error details | `decode_json`, `decode_object`, `decode_text`, `JVal`, `JResult` |
| Canonical JSON (sorted raw-UTF-8 keys, minimal escapes, no floats) and sorted compact JSON | `canonical_bytes`, `encode_bytes`, `JBytes` |
| Build values | `jv_obj`, `jv_arr`, `jv_str`, `jv_int`, `jv_bool`, `jv_float`, `jv_set`, `jv_push`, `jv_get`, `jv_has`, `jv_without` |
| Strict builders | `jv_set_take`, `jv_push_take`, `jv_get_copy`, `jv_without_copy` |
| Frames: u32 big-endian length, 1 MiB default, 4 MiB hard cap, checked before allocation | `encode_frame`, `check_length`, `FrameDecoder`, `clamp_max_frame` |
| Envelope validation in contract order, session identity, role checks | `Envelope`, `EnvIds`, `Session`, `parse_envelope`, `validate_envelope`, `encode_envelope` |
| Version negotiation | `negotiate_version`, `negotiate_hello` |
| Error, Claim and ExpertResult safety rules | `WireError`, `error_value`, `validate_error_object`, `validate_claim`, `validate_expert_result` |
| SHA-256 of canonical JSON | `tigr_wire.digest.canonical_digest`, `canonical_digest_without` |
| Frames over TCP and mutual TLS | `tigr_wire.tcp.*`, `tigr_wire.tlsx.*` |

## Dependencies

The core has no import edges. Optional: tigr_sha256 (digest), tigr_net (tcp), tigr_tls + tigr_net +
tigr_sha256 (tlsx).
