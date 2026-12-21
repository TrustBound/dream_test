# Dream Test 2.1.2 Release Notes

**Release Date:** 2026-07-06

Dream Test 2.1.2 widens the `gleam_stdlib` version constraint so Dream Test can
be installed alongside packages that require `gleam_stdlib` 1.x. Thanks to
[@aschrijver](https://github.com/aschrijver) for reporting the issue and
verifying the wider range works.

## Key Highlights

This tag widens the standard library requirement. The change reached Hex in 2.1.3.

## What's New

### ✅ gleam_stdlib 1.x support

The `gleam_stdlib` constraint is now `>= 0.60.0 and < 2.0.0` (previously
`< 1.0.0`). The full test suite and all examples pass against
`gleam_stdlib` 1.0.3.

## Files of interest

- `gleam.toml`
- `COMPATIBILITY.md`
- `examples/snippets/test/snippets/reporters/json_formatting.gleam`

## Testing

Check dependency resolution with a package that requires gleam_stdlib 1.x.

## Upgrading

Use 2.1.3 for the wider dependency range. Version 2.1.2 was tagged but was never published to Hex.

## Documentation

[Browse the source and examples for 2.1.2](https://github.com/TrustBound/dream_test/tree/2.1.2).

## Community

[Report issues](https://github.com/TrustBound/dream_test/issues) with the Gleam and Erlang versions and a small reproducer.
