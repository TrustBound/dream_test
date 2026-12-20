# Dream Test 3.1.0 Release Notes

**Release Date:** 2026-12-20

Dream Test 3.1.0 tests code that ends the BEAM. `vm.run` runs a `main` in a
new BEAM, so a test can check the exit code, stdout and stderr of a
command-line program, and the lines that run there count toward line
coverage.

## Key Highlights

- **Test code that ends the BEAM**: `vm.run` runs a public function in a new BEAM and returns its exit code, stdout and stderr, and the lines it runs count toward coverage, also the line that calls `erlang:halt`
- **Nothing breaks**: every public module of 3.0.0 is public in 3.1.0, and CI fails when a docs page shows a hidden type

## What's New

### Test Code That Ends the BEAM

`erlang:halt` stops the BEAM at once, so a test cannot call a function that
halts. `dream_test/vm` runs that function in a new BEAM:

- `vm.run(config:, main:, input:)` runs a public, named function with one
  input value and returns a `VmOutcome`: how it ended (`Returned`, `Halted`
  or `Crashed`), the exit code, stdout and stderr.
- `vm.new()`, `vm.arguments`, `vm.environment`, `vm.directory` and
  `vm.timeout_ms` build the config. The default timeout is 30 seconds.
- `vm.format_error` explains each `VmError`, for example a `main` that is
  not a named public function, or an input that holds a process.
- With coverage on, the new BEAM writes its line counts before it halts, and
  the coverage report adds them. A run that times out still counts the lines
  that ran.

`vm.run` needs macOS or Linux. The guide
[Test a program that ends the BEAM](https://github.com/TrustBound/dream_test/blob/main/docs/guides/testing-commands.md)
shows a whole test of a command-line program, from the tested example
project `examples/command_line`.

### A Check on the Docs

CI builds the docs and fails when a page shows `@internal`, the mark of a
hidden type in a public signature.

## Bug Fixes

- A coverage run keeps the line counts that new BEAMs send in one table, with one count for each line. Before, each new BEAM wrote a new copy of all the counts, and a test suite with many new BEAMs could fill the literal area of the BEAM

## Testing

- 1318 tests run, 0 failed, with 100.0% line coverage of `src` (4241 of 4241 lines). Apple M1 Max, OTP 29, Gleam 1.19.2

## Upgrading

Update your dependencies:

```toml
[dev-dependencies]
dream_test = ">= 3.1.0 and < 4.0.0"
```

Then run:

```bash
gleam deps update dream_test
```

### Migration Guide

#### From 3.0.0

Nothing changes. Every public module, type and function of 3.0.0 is at the
same place in 3.1.0, and a test imports each of them from its 3.0.0 place.

#### From 2.x

Read the
[Upgrade from Dream Test 2.x to 3.0.0](https://github.com/TrustBound/dream_test/blob/main/docs/guides/upgrading-to-3.md)
guide. It covers 3.1.0 too.

## Documentation

- [Test a program that ends the BEAM](https://github.com/TrustBound/dream_test/blob/main/docs/guides/testing-commands.md)
- [Reference](https://github.com/TrustBound/dream_test/blob/main/docs/guides/reference.md)
- [Changelog](https://github.com/TrustBound/dream_test/blob/main/CHANGELOG.md)

## Community

- [Discussions](https://github.com/TrustBound/dream/discussions)
- [Report Issues](https://github.com/TrustBound/dream_test/issues)
- [Contributing](https://github.com/TrustBound/dream_test/blob/main/README.md#contributing)
