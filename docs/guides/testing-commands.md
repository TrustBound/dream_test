# Test a program that ends the BEAM

A command-line program often ends with `erlang:halt/1`, so the shell sees its exit code. A test cannot call that code directly: the halt ends the test run too. `vm.run` runs the code in a new BEAM, gives the test the real exit code, stdout and stderr, and adds the lines that ran there to your coverage report. So the line that halts counts toward a coverage minimum of 100%, with no exclusion.

## Table of Contents

- [What you'll build](#what-youll-build)
- [Before you start](#before-you-start)
- [The program](#the-program)
- [Step 1: Write a main that runs in the new BEAM](#step-1-write-a-main-that-runs-in-the-new-beam)
- [Step 2: Check the output and the exit code](#step-2-check-the-output-and-the-exit-code)
- [Step 3: Run the tests with coverage](#step-3-run-the-tests-with-coverage)
- [How the halt is counted](#how-the-halt-is-counted)
- [What vm.run returns](#what-vmrun-returns)
- [Common pitfalls](#common-pitfalls)
- [Where to go next](#where-to-go-next)

## What you'll build

In this guide you'll:

- Run a command-line `main` in a new BEAM, with the arguments you choose.
- Check its stdout, its stderr and its exit code.
- Measure every line of the program, the halt included, at 100% coverage.

The code is the `examples/command_line` project in the Dream Test repository.

## Before you start

You need Dream Test 4.0.0, on macOS or Linux.

```sh
gleam add --dev dream_test
```

`vm.run` starts `erl` from the Erlang/OTP of the test run, with the same code path. Each run takes about a quarter of a second.

## The program

`greet <name>` prints a greeting. Any other command prints the usage to stderr and ends the BEAM with exit code 1.

### The program to test <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/command_line/src/command_line.gleam#L4-L48"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```gleam
import gleam/io.{println, println_error}

/// Read the command line and print a greeting or a usage error.
///
/// ## Example
///
/// ```gleam
/// import command_line.{main}
///
/// pub fn demonstrate() {
///   main()
/// }
/// ```
pub fn main() -> Nil {
  run(arguments())
}

/// Run one command.
///
/// ## Example
///
/// ```gleam
/// import command_line.{run}
///
/// pub fn demonstrate() {
///   run(["greet", "Ada"])
/// }
/// ```
pub fn run(arguments: List(String)) -> Nil {
  case arguments {
    ["greet", name] -> println("Hello, " <> name <> "!")
    _ -> fail("usage: greet <name>")
  }
}

fn fail(message: String) -> Nil {
  println_error(message)
  halt(1)
}

@external(erlang, "command_line_ffi", "arguments")
fn arguments() -> List(String)

@external(erlang, "erlang", "halt")
fn halt(code: Int) -> Nil
```

`command_line_ffi.arguments` returns `init:get_plain_arguments()` as strings.

## Step 1: Write a main that runs in the new BEAM

`vm.run` calls a function in the new BEAM by its module and name. So it must be a public, named function, not an anonymous `fn`. It takes one input, which must be data: a process, a reference, a port or a function does not exist in the new BEAM.

### The imports of the test module <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/command_line/test/command_line_test.gleam#L1-L13"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```gleam
import command_line
import dream_test/coverage.{set_minimum_percent, set_show_missing}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  set_default_timeout_ms, set_exit_on_failure, set_progress_reporter,
  set_results_reporters,
}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import dream_test/vm.{type VmOutcome, Halted, arguments, format_error}
import gleam/result.{map_error, try}
```

### A main for the new BEAM, and a helper that runs it <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/command_line/test/command_line_test.gleam#L31-L87"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```gleam
/// Runs in the new BEAM, which reads the arguments that `arguments` gives
/// it.
pub fn run_main(_input: Nil) -> Nil {
  command_line.main()
}

pub fn tests() -> TestSuite {
  describe("command_line", [
    it("prints a greeting", fn() {
      // Act
      use outcome <- try(run_with(["greet", "Ada"]))

      // Assert
      outcome.stdout
      |> should
      |> match_equal("Hello, Ada!\n")
      |> require_match("expected the greeting on stdout")
    }),
    it("ends with exit code 1 for an unknown command", fn() {
      // Act
      use outcome <- try(run_with(["wave"]))

      // Assert
      outcome.exit_code
      |> should
      |> match_equal(1)
      |> require_match("expected exit code 1")
    }),
    it("ends an unknown command with a halt", fn() {
      // Act
      use outcome <- try(run_with(["wave"]))

      // Assert
      outcome.ending
      |> should
      |> match_equal(Halted)
      |> require_match("expected a halt")
    }),
    it("prints the usage to stderr for an unknown command", fn() {
      // Act
      use outcome <- try(run_with(["wave"]))

      // Assert
      outcome.stderr
      |> should
      |> match_equal("usage: greet <name>\n")
      |> require_match("expected the usage on stderr")
    }),
  ])
}

fn run_with(command: List(String)) -> Result(VmOutcome, String) {
  vm.new()
  |> arguments(command)
  |> vm.run(main: run_main, input: Nil)
  |> map_error(format_error)
}
```

`arguments` sets the plain arguments of the new BEAM, so `command_line.main` reads them as it does from a shell. `format_error` turns a `VmError` into a message for the failed test. `vm.new` and `vm.run` stay qualified, because `runner` and `coverage` have a `new` and a `run` too.

## Step 2: Check the output and the exit code

Each test runs the program one time and checks one thing.

### The tests <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/command_line/test/command_line_test.gleam#L37-L87"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```gleam
pub fn tests() -> TestSuite {
  describe("command_line", [
    it("prints a greeting", fn() {
      // Act
      use outcome <- try(run_with(["greet", "Ada"]))

      // Assert
      outcome.stdout
      |> should
      |> match_equal("Hello, Ada!\n")
      |> require_match("expected the greeting on stdout")
    }),
    it("ends with exit code 1 for an unknown command", fn() {
      // Act
      use outcome <- try(run_with(["wave"]))

      // Assert
      outcome.exit_code
      |> should
      |> match_equal(1)
      |> require_match("expected exit code 1")
    }),
    it("ends an unknown command with a halt", fn() {
      // Act
      use outcome <- try(run_with(["wave"]))

      // Assert
      outcome.ending
      |> should
      |> match_equal(Halted)
      |> require_match("expected a halt")
    }),
    it("prints the usage to stderr for an unknown command", fn() {
      // Act
      use outcome <- try(run_with(["wave"]))

      // Assert
      outcome.stderr
      |> should
      |> match_equal("usage: greet <name>\n")
      |> require_match("expected the usage on stderr")
    }),
  ])
}

fn run_with(command: List(String)) -> Result(VmOutcome, String) {
  vm.new()
  |> arguments(command)
  |> vm.run(main: run_main, input: Nil)
  |> map_error(format_error)
}
```

## Step 3: Run the tests with coverage

Turn on coverage as usual. Each `vm.run` takes a few hundred milliseconds, so give the tests a longer timeout than the default.

### The test main <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/command_line/test/command_line_test.gleam#L15-L29"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```gleam
// `new` and `run` are in more than one of these modules, so they stay
// qualified. `runner.coverage` has the name of the `coverage` module.
pub fn main() {
  runner.new([tests()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_default_timeout_ms(30_000)
  |> runner.coverage(
    coverage.new()
    |> set_show_missing()
    |> set_minimum_percent(100.0),
  )
  |> set_exit_on_failure()
  |> runner.run()
}
```

`gleam test` runs the four tests, then prints the coverage table:

### The coverage table <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/command_line/test/outputs/coverage_table.txt"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```text
Coverage
File                      Lines  Cover   Missing
src/command_line.gleam    6/6    100.0%
src/command_line_ffi.erl  1/1    100.0%
Total                     7/7    100.0%
```

Every line of `src` ran in a new BEAM, and every line counts, `halt(1)` too.

## How the halt is counted

The BEAM keeps line counts in memory, and `erlang:halt` runs no Erlang code, so the counts of a new BEAM end with it. `vm.run` works around this:

1. The new BEAM loads a copy of each module that the coverage run measures, with the same lines.
2. In the copy, each direct call to `erlang:halt`, and each `fun erlang:halt/1`, first writes the line counts to a file, then halts with the same arguments. Your code does not change, and the exit code is the real one.
3. When `main` returns or raises, the new BEAM writes the counts too, and halts with 0 or 1, as `gleam run` does.
4. The test run adds the counts to its coverage report.

Without a coverage run, the new BEAM runs your code as it is.

## What vm.run returns

| In the new BEAM | `vm.run` returns |
| --- | --- |
| `main` returns | `Ok(VmOutcome(ending: Returned, exit_code: 0, ..))` |
| A measured module calls `erlang:halt(n)` | `Ok(VmOutcome(ending: Halted, exit_code: n, ..))` |
| `main` raises | `Ok(VmOutcome(ending: Crashed(reason), exit_code: 1, ..))`, with the error on stderr too |
| It runs past `vm.set_timeout_ms` | `Error(TimedOut(..))`. The lines that ran still count. |
| With coverage on, it ends with no counts written | `Error(NoReport(..))` |
| `main` is anonymous, or private | `Error(NotANamedFunction(..))` or `Error(NotPublic(..))` |
| The input holds a process, reference, port or function | `Error(InputNotPortable(..))` |

## Common pitfalls

- **`NoReport` with coverage on.** The halt ran in a module that coverage does not measure, such as a test module or a dependency, or it went through `apply` or `init:stop`. Halt with a direct call to `erlang:halt` in `src`.
- **The test times out before `vm.run` does.** The default test timeout is 5 seconds. Set `runner.set_default_timeout_ms`, and keep `vm.set_timeout_ms` (30 seconds by default) below it.
- **`main` waits for stdin.** The new BEAM uses stdin to stop when the test asks it to, so `main` cannot read it.
- **Windows.** `vm.run` needs macOS or Linux, and returns `UnsupportedPlatform` on Windows.

## Where to go next

- [Measure line coverage and gate CI on it](https://github.com/TrustBound/dream_test/blob/main/docs/guides/coverage.md): the coverage table, minimums and report files.
- The `dream_test/vm` module docs: every setting of `vm.new`.
