//// Black-box tests of `dream_test/vm`.
////
//// Each test that measures a fixture creates its own project with its own
//// module, so tests that run at the same time never measure the same
//// module.

import dream_test/child_timeout.{describe_with_child_timeout}
import dream_test/coverage.{finish, start}
import dream_test/coverage_project_support.{
  add_source, compile_source, project, project_config,
}
import dream_test/coverage_reports/report.{
  type CoverageReport, type LineCoverage, LineCoverage, files, get_source_path,
  lines,
}
import dream_test/matchers.{match_equal, match_substring, require_match, should}
import dream_test/reporters/coverage.{format_coverage_error} as _
import dream_test/unit.{it}
import dream_test/vm.{
  type VmConfig, type VmError, type VmOutcome, Crashed, Halted, InputNotPortable,
  NoReport, NotANamedFunction, NotPublic, Returned, TimedOut,
  UnsupportedPlatform, VmOutcome, arguments, directory, environment,
  format_error, new, run, set_timeout_ms,
}
import gleam/dict.{from_list}
import gleam/dynamic.{type Dynamic, int}
import gleam/erlang/process.{self}
import gleam/io.{println, println_error}
import gleam/list.{filter, flat_map, key_find, map}
import gleam/result.{map_error, try, unwrap}
import gleam/string.{contains, inspect, starts_with}

// `map` is in `gleam/list` and in `gleam/result`, so both stay qualified.

// ---------------------------------------------------------------------------
// Mains that run in the new BEAM
// ---------------------------------------------------------------------------

pub fn return_nil(_input: Nil) -> Nil {
  Nil
}

pub fn print_line(text: String) -> Nil {
  println(text)
}

pub fn print_error_line(text: String) -> Nil {
  println_error(text)
}

pub fn crash(message: String) -> Nil {
  panic as message
}

@external(erlang, "dream_test_vm_test_ffi", "call_fixture")
pub fn call_fixture(call: #(String, String, List(Dynamic))) -> Nil

@external(erlang, "dream_test_vm_test_ffi", "print_arguments")
pub fn print_arguments(input: Nil) -> Nil

@external(erlang, "dream_test_vm_test_ffi", "print_environment")
pub fn print_environment(name: String) -> Nil

@external(erlang, "dream_test_vm_test_ffi", "print_directory")
pub fn print_directory(input: Nil) -> Nil

@external(erlang, "dream_test_vm_test_ffi", "print_input")
pub fn print_input(input: a) -> Nil

@external(erlang, "dream_test_vm_test_ffi", "halt_here")
pub fn halt_here(code: Int) -> Nil

@external(erlang, "dream_test_vm_test_ffi", "suspend_watcher_and_wait")
pub fn suspend_watcher_and_wait(input: Nil) -> Nil

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

pub fn tests() {
  describe_with_child_timeout("vm.run", [
    it("returns Returned and exit code 0 when main returns", fn() {
      // Act
      let actual_value =
        new()
        |> run(main: return_nil, input: Nil)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(VmOutcome(Returned, 0, "", "")))
      |> require_match("expected Returned with exit code 0")
    }),
    it("returns what main writes to stdout", fn() {
      // Act
      use outcome <- try(
        new() |> run(main: print_line, input: "hello") |> outcome_of,
      )

      // Assert
      outcome.stdout
      |> should
      |> match_equal("hello\n")
      |> require_match("expected the line on stdout")
    }),
    it("returns what main writes to stderr", fn() {
      // Act
      use outcome <- try(
        new() |> run(main: print_error_line, input: "oops") |> outcome_of,
      )

      // Assert
      outcome.stderr
      |> should
      |> match_equal("oops\n")
      |> require_match("expected the line on stderr")
    }),
    it("gives main the arguments as plain arguments", fn() {
      // Act
      use outcome <- try(
        new()
        |> arguments(["up", "two words"])
        |> run(main: print_arguments, input: Nil)
        |> outcome_of,
      )

      // Assert
      outcome.stdout
      |> should
      |> match_equal("[\"up\",\"two words\"]\n")
      |> require_match("expected both arguments")
    }),
    it("adds the environment variables", fn() {
      // Act
      use outcome <- try(
        new()
        |> environment([#("DREAM_TEST_VM_NAME", "value")])
        |> run(main: print_environment, input: "DREAM_TEST_VM_NAME")
        |> outcome_of,
      )

      // Assert
      outcome.stdout
      |> should
      |> match_equal("value\n")
      |> require_match("expected the variable")
    }),
    it("runs main in the directory", fn() {
      // Act
      use outcome <- try(
        new()
        |> directory("test")
        |> run(main: print_directory, input: Nil)
        |> outcome_of,
      )

      // Assert
      outcome.stdout
      |> should
      |> match_equal(current_directory() <> "/test\n")
      |> require_match("expected the test directory")
    }),
    it("sends tuples, lists and maps in the input", fn() {
      // Act
      use outcome <- try(
        new()
        |> run(main: print_input, input: #(
          1,
          ["two"],
          from_list([#("three", 3)]),
        ))
        |> outcome_of,
      )

      // Assert
      outcome.stdout
      |> should
      |> match_equal("{1,[<<\"two\">>],#{<<\"three\">> => 3}}\n")
      |> require_match("expected the same input")
    }),
    it("returns Crashed and exit code 1 when main panics", fn() {
      // Arrange
      use outcome <- try(new() |> run(main: crash, input: "boom") |> outcome_of)

      // Act
      let actual_value = get_crash_details(outcome)

      // Assert
      actual_value
      |> should
      |> match_equal(#(True, 1))
      |> require_match("expected Crashed with the panic and exit code 1")
    }),
    it("writes the crash to stderr", fn() {
      // Act
      use outcome <- try(new() |> run(main: crash, input: "boom") |> outcome_of)

      // Assert
      outcome.stderr
      |> should
      |> match_substring("exception error: ")
      |> require_match("expected the crash on stderr")
    }),
    it("returns Halted and the exit code of a halt in a measured module", fn() {
      // Act
      use #(outcome, _lines) <- try(
        measure_cli("vm_cli_exit", fn() {
          run_cli("vm_cli_exit", "halt_with", [int(3)])
        }),
      )

      // Assert
      outcome
      |> should
      |> match_equal(Ok(VmOutcome(Halted, 3, "", "")))
      |> require_match("expected Halted with exit code 3")
    }),
    it("counts the line of a halt in a measured module", fn() {
      // Act
      let actual_value =
        measure_cli("vm_cli_counted", fn() {
          run_cli("vm_cli_counted", "halt_with", [int(3)])
        })
        |> result.map(fn(measured) { measured.1 })

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(cli_lines([#(3, 1)])))
      |> require_match("expected line 3 to run once")
    }),
    it("adds the counts of two runs", fn() {
      // Act
      let actual_value =
        measure_cli("vm_cli_twice", fn() {
          let _ = run_cli("vm_cli_twice", "halt_with", [int(3)])
          run_cli("vm_cli_twice", "halt_with", [int(3)])
        })
        |> result.map(fn(measured) { measured.1 })

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(cli_lines([#(3, 2)])))
      |> require_match("expected line 3 to run twice")
    }),
    it("adds the counts that many new BEAMs send for one line", fn() {
      // Act
      let actual_value =
        measure_cli("vm_cli_many", fn() {
          send_child_counts("vm_cli_many", 500, 3, 3)
        })
        |> result.map(fn(measured) { measured.1 })

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(cli_lines([#(3, 500)])))
      |> require_match("expected line 3 to run 500 times")
    }),
    it(
      "keeps the counts of many new BEAMs in a size that does not grow with each one",
      fn() {
        // Act
        let actual_value =
          measure_cli("vm_cli_growth", fn() {
            send_child_counts("vm_cli_growth", 500, 1, 200)
          })
          |> result.map(fn(measured) { measured.0 < 100_000 })

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(True))
        |> require_match(
          "expected the persistent terms to grow by less than 100,000 bytes",
        )
      },
    ),
    it("counts a halt with no exit code", fn() {
      // Act
      let actual_value =
        measure_cli("vm_cli_default", fn() {
          run_cli("vm_cli_default", "halt_default", [])
        })

      // Assert
      actual_value
      |> should
      |> match_equal(
        Ok(#(Ok(VmOutcome(Halted, 0, "", "")), cli_lines([#(4, 1)]))),
      )
      |> require_match("expected Halted with exit code 0 and line 4")
    }),
    it("counts a halt with options", fn() {
      // Act
      let actual_value =
        measure_cli("vm_cli_options", fn() {
          run_cli("vm_cli_options", "halt_with_options", [int(4)])
        })

      // Assert
      actual_value
      |> should
      |> match_equal(
        Ok(#(Ok(VmOutcome(Halted, 4, "", "")), cli_lines([#(5, 1)]))),
      )
      |> require_match("expected Halted with exit code 4 and line 5")
    }),
    it("counts a halt through a function reference", fn() {
      // Act
      let actual_value =
        measure_cli("vm_cli_reference", fn() {
          run_cli("vm_cli_reference", "halt_by_reference", [int(5)])
        })

      // Assert
      actual_value
      |> should
      |> match_equal(
        Ok(#(Ok(VmOutcome(Halted, 5, "", "")), cli_lines([#(6, 1)]))),
      )
      |> require_match("expected Halted with exit code 5 and line 6")
    }),
    it("returns TimedOut when main runs past the timeout", fn() {
      // Act
      let actual_value =
        new()
        |> set_timeout_ms(5000)
        |> run(
          main: call_fixture,
          input: #("timer", "sleep", [
            int(60_000),
          ]),
        )

      // Assert
      actual_value
      |> should
      |> match_equal(Error(TimedOut(5000, "", "")))
      |> require_match("expected TimedOut")
    }),
    it("counts the lines that ran before the timeout", fn() {
      // Act
      let actual_value =
        measure_cli("vm_cli_wait", fn() {
          new()
          |> set_timeout_ms(5000)
          |> run(main: call_fixture, input: #("vm_cli_wait", "wait", []))
        })

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(#(Error(TimedOut(5000, "", "")), cli_lines([#(7, 1)]))))
      |> require_match("expected TimedOut and line 7")
    }),
    it("kills a new BEAM that does not answer a stop request", fn() {
      // Act
      let actual_value =
        new()
        |> set_timeout_ms(5000)
        |> run(main: suspend_watcher_and_wait, input: Nil)
        |> map_error(fn(error) { get_timeout_details(error) })

      // Assert
      actual_value
      |> should
      |> match_equal(Error(#(5000, True)))
      |> require_match("expected TimedOut with the output, after the kill")
    }),
    it("returns NoReport for a halt in a module that is not measured", fn() {
      // Act
      let actual_value =
        new()
        |> run(main: halt_here, input: 6)

      // Assert
      actual_value
      |> should
      |> match_equal(Error(NoReport(6, "", "")))
      |> require_match("expected NoReport with exit code 6")
    }),
    it("returns Halted for a halt with no coverage run", fn() {
      // Act
      let actual_value = run_without_coverage(new(), halt_here, 6)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(VmOutcome(Halted, 6, "", "")))
      |> require_match("expected Halted with exit code 6")
    }),
    it("returns NotANamedFunction for an anonymous function", fn() {
      // Act
      let actual_value =
        new()
        |> run(main: fn(_input) { Nil }, input: Nil)
        |> error_of
        |> result.map(fn(error) { has_anonymous_name(error) })

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(True))
      |> require_match("expected NotANamedFunction")
    }),
    it("returns NotPublic for a private function", fn() {
      // Act
      let actual_value =
        new()
        |> run(main: private_main, input: Nil)

      // Assert
      actual_value
      |> should
      |> match_equal(Error(NotPublic("dream_test@vm_test", "private_main")))
      |> require_match("expected NotPublic")
    }),
    it("returns InputNotPortable for a process in the input", fn() {
      // Act
      let actual_value =
        new()
        |> run(main: print_input, input: #(1, [self()]))
        |> error_of
        |> result.map(fn(error) { has_process_value(error) })

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(True))
      |> require_match("expected InputNotPortable naming the pid")
    }),
    it("returns UnsupportedPlatform on Windows", fn() {
      // Act
      let actual_value = run_on_windows(new(), return_nil, Nil)

      // Assert
      actual_value
      |> should
      |> match_equal(Error(UnsupportedPlatform("{win32,nt}")))
      |> require_match("expected UnsupportedPlatform")
    }),
    it("asks a closed port to stop without a crash", fn() {
      // Act
      let actual_value = ask_closed_port_to_stop()

      // Assert
      actual_value
      |> should
      |> match_equal(Nil)
      |> require_match("expected no crash")
    }),
  ])
}

fn private_main(_input: Nil) -> Nil {
  Nil
}

@external(erlang, "dream_test_vm_test_ffi", "current_directory")
fn current_directory() -> String

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

@external(erlang, "dream_test_vm_test_ffi", "cli_source")
fn cli_source(module: String) -> String

@external(erlang, "dream_test_vm_test_ffi", "run_without_coverage")
fn run_without_coverage(
  config: VmConfig,
  main: fn(input) -> a,
  input: input,
) -> Result(VmOutcome, VmError)

@external(erlang, "dream_test_vm_test_ffi", "run_on_windows")
fn run_on_windows(
  config: VmConfig,
  main: fn(input) -> a,
  input: input,
) -> Result(VmOutcome, VmError)

@external(erlang, "dream_test_vm_test_ffi", "send_child_counts")
fn send_child_counts(
  module: String,
  times: Int,
  first_line: Int,
  last_line: Int,
) -> Int

@external(erlang, "dream_test_vm_test_ffi", "ask_closed_port_to_stop")
fn ask_closed_port_to_stop() -> Nil

/// Create a project with the fixture module `module`, and return its
/// source directory.
fn cli_project(module: String) -> String {
  let source_directory = project(module)
  add_source(source_directory, module <> ".erl", cli_source(module))
  compile_source(source_directory, module <> ".erl", "debug_info")
  source_directory
}

/// The path of the fixture module in a coverage report.
fn cli_path(module: String) -> String {
  "test/../build/coverage/projects/" <> module <> "/src/" <> module <> ".erl"
}

/// The lines of the fixture module, where `ran` holds the lines that ran
/// and how many times.
fn cli_lines(ran: List(#(Int, Int))) -> List(LineCoverage) {
  map([3, 4, 5, 6, 7], fn(line) {
    let calls = key_find(ran, line) |> unwrap(0)
    LineCoverage(line: line, calls: calls)
  })
}

/// Measure the fixture module `module` while `work` runs, and return its
/// lines.
fn measure_cli(
  module: String,
  work: fn() -> a,
) -> Result(#(a, List(LineCoverage)), String) {
  let source_directory = cli_project(module)
  let assert Ok(session) = start(project_config(source_directory))
  let value = work()
  case finish(session) {
    Ok(coverage_report) -> Ok(#(value, lines_of(coverage_report, module)))
    Error(reason) -> Error(format_coverage_error(reason))
  }
}

fn lines_of(
  coverage_report: CoverageReport,
  module: String,
) -> List(LineCoverage) {
  files(coverage_report)
  |> filter(fn(file) { get_source_path(file) == cli_path(module) })
  |> flat_map(lines)
}

/// Run the fixture function `function` of `module` with `arguments`.
fn run_cli(
  module: String,
  function: String,
  fixture_arguments: List(Dynamic),
) -> Result(VmOutcome, VmError) {
  new()
  |> run(main: call_fixture, input: #(module, function, fixture_arguments))
}

fn outcome_of(result: Result(VmOutcome, VmError)) -> Result(VmOutcome, String) {
  map_error(result, format_error)
}

fn error_of(result: Result(VmOutcome, VmError)) -> Result(VmError, String) {
  case result {
    Error(error) -> Ok(error)
    Ok(outcome) -> Error("expected an error, got " <> inspect(outcome))
  }
}

fn get_crash_details(outcome: VmOutcome) {
  case outcome.ending {
    Crashed(reason:) -> #(contains(reason, "boom"), outcome.exit_code)
    _ -> #(False, outcome.exit_code)
  }
}

fn get_timeout_details(error) {
  case error {
    TimedOut(timeout_ms:, stdout:, ..) -> #(
      timeout_ms,
      starts_with(stdout, "waiting\n"),
    )
    _ -> #(0, False)
  }
}

fn has_anonymous_name(error) -> Bool {
  case error {
    NotANamedFunction(name:) -> starts_with(name, "-")
    _ -> False
  }
}

fn has_process_value(error) -> Bool {
  case error {
    InputNotPortable(value:) -> starts_with(value, "<")
    _ -> False
  }
}
