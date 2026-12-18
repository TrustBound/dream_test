# Dream Test 3.1.0 Release Notes

**Release Date:** not released yet

Dream Test 3.1.0 tests code that ends the BEAM. `vm.run` runs a `main` in a
new BEAM, so a test can check the exit code, stdout and stderr of a
command-line program, and the lines that run there count toward line
coverage. This release also hides the modules that are how Dream Test runs
tests.

## Key Highlights

- **Test code that ends the BEAM**: `vm.run` runs a public function in a new BEAM and returns its exit code, stdout and stderr, and the lines it runs count toward coverage, also the line that calls `erlang:halt`
- **A smaller public API**: the modules that are how Dream Test runs tests are hidden, and CI fails when a docs page shows a hidden type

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

### A Smaller Public API

These modules are how Dream Test runs tests, and they are now hidden under
`dream_test/internal/`:

- `dream_test/parallel`
- `dream_test/sandbox`
- `dream_test/gherkin/step_trie`
- `dream_test/reporters/hook_failures`
- `dream_test/coverage/format`

CI builds the docs and fails when a page shows `@internal`, the mark of a
hidden type in a public signature.

## Testing

- 1312 tests run, 0 failed, with 100.0% line coverage of `src` (4223 of 4223 lines). Apple M1 Max, OTP 29, Gleam 1.19.2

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

Code that uses only `runner`, `unit`, `suite`, the matchers, the reporters
and Gherkin features needs no change. Code that imported a hidden module
changes like this:

| 3.0.0 | 3.1.0 |
|---|---|
| `parallel.ParallelConfig` | `types.ParallelConfig` |
| `step_trie.CapturedInt`, `CapturedFloat`, `CapturedString`, `CapturedWord`, `CapturedValue` | the same names in `dream_test/gherkin/types` |
| `step_trie.StepMatch` | `gherkin/types.StepMatch` |
| `step_trie.lookup` | `steps.find_step` |
| `parallel.run_tree_parallel` and the other `parallel` functions | `dream_test/runner` |
| `sandbox.run_isolated` and the other `sandbox` functions | Nothing. Each `it` runs in its own process with a timeout, set with `runner.default_timeout_ms`. |
| `reporters/hook_failures`, `coverage/format` | Nothing. They are parts of the built-in reporters. |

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
