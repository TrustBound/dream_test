# Compatibility

## Dream Test 4.0.0

The release candidate was tested with Gleam 1.19.2, Erlang/OTP 29 and the root manifest below. CI uses Erlang/OTP 28. Native coverage needs the JIT.

| Dependency | Tested version |
|---|---|
| `dream_errors` | 2.0.0 |
| `gleam_erlang` | 1.3.0 |
| `gleam_json` | 3.1.0 |
| `gleam_otp` | 1.2.0 |
| `gleam_regexp` | 1.1.1 |
| `gleam_stdlib` | 1.0.3 |

For the 3.1 API changes, see [Upgrading](releases/release-4.0.0.md#upgrading).

## Previous compatibility checks

| Package      | Minimum | Maximum | Status |
|--------------|---------|---------|--------|
| gleam_erlang | 1.0.0   | 1.3.0   | Tested |
| gleam_json   | 3.0.2   | 3.1.0   | Tested |
| gleam_otp    | 1.1.0   | 1.2.0   | Tested |
| gleam_regexp | 1.0.0   | 1.1.1   | Tested |
| gleam_stdlib | 0.60.0  | 1.0.3   | Tested |

All versions tested with: `gleam test`

Last tested: 2026-07-06
