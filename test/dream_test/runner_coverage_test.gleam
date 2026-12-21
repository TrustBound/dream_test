//// Black-box tests of `runner.coverage`.
////
//// Each test runs a main from test/dream_test/coverage_runner_mains.gleam in
//// a new `erl` process, because the main ends by stopping its BEAM, then
//// checks the exact output (stdout and stderr together) and the exit status.
//// The tests that change DREAM_TEST_COVERAGE do it in a child node, because
//// environment variables belong to the whole BEAM.

import dream_test/child_timeout.{describe_with_child_timeout}
import dream_test/coverage
import dream_test/coverage_child_support.{run_in_child}
import dream_test/matchers.{be_equal, or_fail_with, should, succeed}
import dream_test/runner.{Output, coverage_from_environment, output, run}
import dream_test/unit.{describe, group, it}
import gleam/erlang/process.{type Subject, new_subject, receive, send}
import gleam/list.{reverse}
import gleam/option.{type Option, None, Some}

pub fn tests() {
  describe_with_child_timeout("runner.coverage", [
    it("prints the table with a Missing column and exits 0", fn() {
      run_main("passing_run_with_missing_lines")
      |> should
      |> be_equal(#(
        0,
        "\nCoverage\n"
          <> "File                                             Lines  Cover  Missing\n"
          <> "test/coverage_fixtures/coverage_fixture_ffi.erl  0/1    0.0%   6\n"
          <> "test/coverage_fixtures/nested/deep.gleam         0/1    0.0%   4\n"
          <> "test/coverage_fixtures/sample.gleam              2/4    50.0%  9, 14\n"
          <> "Total                                            2/6    33.3%\n",
      ))
      |> or_fail_with("expected the table and exit status 0")
    }),
    it("merges the LCOV file of a server that ran in its own BEAM", fn() {
      run_main("server_coverage_merged")
      |> should
      |> be_equal(#(
        0,
        "\nCoverage\n"
          <> "File                                             Lines  Cover   Missing\n"
          <> "test/coverage_fixtures/coverage_fixture_ffi.erl  0/1    0.0%    6\n"
          <> "test/coverage_fixtures/nested/deep.gleam         1/1    100.0%\n"
          <> "test/coverage_fixtures/sample.gleam              2/4    50.0%   9, 14\n"
          <> "Total                                            3/6    50.0%\n",
      ))
      |> or_fail_with("expected the server's lines in the table and exit 0")
    }),
    it("fails below the minimum and exits 1 with exit_on_failure", fn() {
      run_main("below_minimum_with_exit_on_failure")
      |> should
      |> be_equal(#(
        1,
        table()
          <> below_minimum()
          <> "Tests: 1 passed. Exit status 1, because coverage is below the minimum.\n",
      ))
      |> or_fail_with("expected the minimum failure and exit status 1")
    }),
    it("prints a custom report, then exits 1 below the minimum", fn() {
      run_main("custom_reporter_below_minimum_with_exit_on_failure")
      |> should
      |> be_equal(#(
        1,
        "Custom report: 1 passed, 0 failed\n"
          <> table()
          <> below_minimum()
          <> below_minimum_exit_line(),
      ))
      |> or_fail_with("expected the custom report, the failure and status 1")
    }),
    it("names a crashed reporter, runs the rest and exits 1", fn() {
      run_main("crashing_custom_reporter_with_exit_on_failure")
      |> should
      |> be_equal(#(
        1,
        reporter_crash() <> "Custom report: 1 passed, 0 failed\n" <> table(),
      ))
      |> or_fail_with(
        "expected the crash error, the next report, the table and status 1",
      )
    }),
    it("names a crashed reporter as a cause of a coverage failure", fn() {
      run_main("crashing_custom_reporter_below_minimum_with_exit_on_failure")
      |> should
      |> be_equal(#(
        1,
        reporter_crash()
          <> "Custom report: 1 passed, 0 failed\n"
          <> table()
          <> below_minimum()
          <> "Tests: 1 passed. Exit status 1, because a results reporter crashed and coverage is below the minimum.\n",
      ))
      |> or_fail_with("expected both causes in the exit line and status 1")
    }),
    it("fails files below the per-file minimum and exits 1", fn() {
      run_main("below_minimum_per_file_with_exit_on_failure")
      |> should
      |> be_equal(#(
        1,
        table() <> below_minimum_per_file() <> below_minimum_exit_line(),
      ))
      |> or_fail_with("expected the per-file failure and exit status 1")
    }),
    it("prints the total and the per-file failure when both fail", fn() {
      run_main("below_both_minimums_with_exit_on_failure")
      |> should
      |> be_equal(#(
        1,
        table()
          <> below_minimum()
          <> below_minimum_exit_line()
          <> below_minimum_per_file()
          <> below_minimum_exit_line(),
      ))
      |> or_fail_with("expected two failure blocks and exit status 1")
    }),
    it("reports a minimum failure but exits 0 without exit_on_failure", fn() {
      run_main("below_minimum_without_exit_on_failure")
      |> should
      |> be_equal(#(
        0,
        table()
          <> below_minimum()
          <> "Tests: 1 passed. The exit status is not changed, because exit_on_failure is off.\n",
      ))
      |> or_fail_with("expected the minimum failure and exit status 0")
    }),
    it("reports a coverage error and exits 1 with exit_on_failure", fn() {
      run_main("missing_source_directory_with_exit_on_failure")
      |> should
      |> be_equal(#(
        1,
        "\nCoverage failed\n"
          <> "  Could not find the source directory \"test/no_such_coverage_directory\".\n"
          <> "  Reason: coverage measures the .gleam and .erl files in this directory, and no directory with this name exists where the tests run.\n"
          <> "  Fix: run `gleam test` from the project folder, or set the path with coverage.source_directory(...).\n"
          <> "\n"
          <> "Tests: 1 passed. Exit status 1, because coverage was requested and did not complete.\n",
      ))
      |> or_fail_with("expected the coverage error and exit status 1")
    }),
    it("prints the table with colour, coverage order and hidden files", fn() {
      run_main("table_options")
      |> should
      |> be_equal(#(
        0,
        "\nCoverage\n"
          <> "File                                             Lines  Cover  Missing\n"
          <> "test/coverage_fixtures/coverage_fixture_ffi.erl  0/1    "
          <> "\u{1b}[31m0.0%\u{1b}[0m   \u{1b}[31m6\u{1b}[0m\n"
          <> "test/coverage_fixtures/sample.gleam              2/4    "
          <> "\u{1b}[33m50.0%\u{1b}[0m  \u{1b}[31m9, 14\u{1b}[0m\n"
          <> "Total                                            3/6    "
          <> "\u{1b}[33m50.0%\u{1b}[0m\n"
          <> "Hidden: 1 file at 100.0%\n",
      ))
      |> or_fail_with("expected the table options and exit status 0")
    }),
    it("prints the Excluded count line without show_excluded", fn() {
      run_main("excluded_summary_without_show_excluded")
      |> should
      |> be_equal(#(
        0,
        "\nCoverage\n"
          <> "File                                         Lines  Cover\n"
          <> "test/coverage_ignore_fixtures/ignored.gleam  0/3    0.0%\n"
          <> "Total                                        0/3    0.0%\n"
          <> "Excluded: 1 file, 6 lines in 1 file\n",
      ))
      |> or_fail_with("expected the table with the Excluded line and exit 0")
    }),
    it("fails an exclusion without a reason and exits 1", fn() {
      run_main("exclusion_without_reason_with_exit_on_failure")
      |> should
      |> be_equal(#(
        1,
        "\nCoverage failed\n"
          <> "  The exclude pattern \"test/coverage_fixtures/nested/**\" has no reason.\n"
          <> "  Reason: coverage.require_exclusion_reasons() is on, so every exclude pattern must say why its files are left out of coverage.\n"
          <> "  Fix: replace coverage.exclude(...) with coverage.exclude_with_reason(pattern: \"test/coverage_fixtures/nested/**\", reason: \"...\").\n"
          <> "\n"
          <> "Tests: 1 passed. Exit status 1, because coverage was requested and did not complete.\n",
      ))
      |> or_fail_with("expected the reason failure and exit status 1")
    }),
    group("environment variables", [
      it("reads the value of a variable that is set", fn() {
        set_environment_variable("DREAM_TEST_ENVIRONMENT_PROBE", "on")
        environment_variable("DREAM_TEST_ENVIRONMENT_PROBE")
        |> should
        |> be_equal(Ok("on"))
        |> or_fail_with("expected the value on")
      }),
      it("reads a variable that is not set as Error(Nil)", fn() {
        environment_variable("DREAM_TEST_ENVIRONMENT_NOT_SET")
        |> should
        |> be_equal(Error(Nil))
        |> or_fail_with("expected Error(Nil)")
      }),
    ]),
    group("runner.coverage_from_environment", [
      it("measures coverage when DREAM_TEST_COVERAGE is 1", fn() {
        run_with_coverage_variable(Some("1"))
        |> should
        |> be_equal(#(0, table()))
        |> or_fail_with("expected the table and exit status 0")
      }),
      it("measures coverage when DREAM_TEST_COVERAGE is true", fn() {
        run_with_coverage_variable(Some("true"))
        |> should
        |> be_equal(#(0, table()))
        |> or_fail_with("expected the table and exit status 0")
      }),
      it("runs without coverage when DREAM_TEST_COVERAGE is not set", fn() {
        run_with_coverage_variable(None)
        |> should
        |> be_equal(#(0, ""))
        |> or_fail_with("expected no output and exit status 0")
      }),
      it("runs without coverage when DREAM_TEST_COVERAGE is 0", fn() {
        run_with_coverage_variable(Some("0"))
        |> should
        |> be_equal(#(0, ""))
        |> or_fail_with("expected no output and exit status 0")
      }),
      it("runs without coverage when DREAM_TEST_COVERAGE is false", fn() {
        run_with_coverage_variable(Some("false"))
        |> should
        |> be_equal(#(0, ""))
        |> or_fail_with("expected no output and exit status 0")
      }),
      it("fails an unknown value and exits 1", fn() {
        run_with_coverage_variable(Some("yes"))
        |> should
        |> be_equal(#(
          1,
          invalid_value_failure("yes")
            <> "Tests: 1 passed. Exit status 1, because coverage was requested and did not complete.\n",
        ))
        |> or_fail_with("expected the invalid value failure and exit status 1")
      }),
      it("fails an unknown value and exits 0 without exit_on_failure", fn() {
        run_measured_main_in_new_vm(
          "dream_test@coverage_runner_mains",
          "coverage_from_environment_without_exit_on_failure",
          [#("DREAM_TEST_COVERAGE", Some("yes"))],
        )
        |> should
        |> be_equal(#(
          0,
          invalid_value_failure("yes")
            <> "Tests: 1 passed. The exit status is not changed, because exit_on_failure is off.\n",
        ))
        |> or_fail_with("expected the invalid value failure and exit status 0")
      }),
      it("writes an unknown value failure to the error output", fn() {
        run_in_child(fn() { error_output_in_child(Some("TRUE")) })
        |> should
        |> be_equal(
          Ok([
            invalid_value_failure("TRUE")
            <> "Tests: 1 passed. The exit status is not changed, because exit_on_failure is off.\n",
          ]),
        )
        |> or_fail_with("expected one failure block on the error output")
      }),
      it("writes an empty value failure to the error output", fn() {
        run_in_child(fn() { error_output_in_child(Some("")) })
        |> should
        |> be_equal(
          Ok([
            invalid_value_failure("")
            <> "Tests: 1 passed. The exit status is not changed, because exit_on_failure is off.\n",
          ]),
        )
        |> or_fail_with("expected one failure block on the error output")
      }),
      it(
        "writes nothing to the error output when the variable is not set",
        fn() {
          run_in_child(fn() { error_output_in_child(None) })
          |> should
          |> be_equal(Ok([]))
          |> or_fail_with("expected no error output")
        },
      ),
    ]),
  ])
}

@external(erlang, "dream_test_coverage_test_ffi", "run_main_in_new_vm")
fn run_main_in_new_vm(module: String, function: String) -> #(Int, String)

/// Like `run_main_in_new_vm`, but the new process also measures `src`. Only
/// the mains that run the `DREAM_TEST_COVERAGE` value paths use it, because
/// no other test reaches these runner lines.
@external(erlang, "dream_test_coverage_test_ffi", "run_measured_main_in_new_vm")
fn run_measured_main_in_new_vm(
  module: String,
  function: String,
  environment: List(#(String, Option(String))),
) -> #(Int, String)

@external(erlang, "dream_test_coverage_test_ffi", "set_environment_variable")
fn set_environment_variable(name: String, value: String) -> Nil

@external(erlang, "dream_test_coverage_test_ffi", "unset_environment_variable")
fn unset_environment_variable(name: String) -> Nil

/// How `runner.coverage_from_environment` reads a variable.
@external(erlang, "dream_test_coverage_ffi", "environment_variable")
fn environment_variable(name: String) -> Result(String, Nil)

fn run_main(function: String) -> #(Int, String) {
  run_main_in_new_vm("dream_test@coverage_runner_mains", function)
}

/// Run the `coverage_from_environment` main with DREAM_TEST_COVERAGE set
/// to `value`, or removed for `None`.
fn run_with_coverage_variable(value: Option(String)) -> #(Int, String) {
  run_measured_main_in_new_vm(
    "dream_test@coverage_runner_mains",
    "coverage_from_environment_with_exit_on_failure",
    [#("DREAM_TEST_COVERAGE", value)],
  )
}

fn invalid_value_failure(value: String) -> String {
  "\nCoverage failed\n"
  <> "  The environment variable DREAM_TEST_COVERAGE has the value \""
  <> value
  <> "\", which does not turn coverage on or off.\n"
  <> "  Reason: runner.coverage_from_environment(...) turns coverage on for 1 or true and off for 0 or false, and it does not guess what other values mean.\n"
  <> "  Fix: set DREAM_TEST_COVERAGE to 1 or true to measure coverage, or set it to 0 or false (or remove it) to run without coverage.\n"
  <> "\n"
}

/// In a child node: set DREAM_TEST_COVERAGE to `value` (or remove it for
/// `None`), run one passing test with `coverage_from_environment`, and
/// return the error output.
fn error_output_in_child(value: Option(String)) -> List(String) {
  change_coverage_variable(value)
  let errors = new_subject()
  let _ =
    runner.new([
      describe("child", [it("passes", fn() { Ok(succeed()) })]),
    ])
    |> output(
      Output(out: fn(_text) { Nil }, error: fn(text) { send(errors, text) }),
    )
    |> coverage_from_environment(coverage.new())
    |> run()
  received_texts(errors, [])
}

fn change_coverage_variable(value: Option(String)) -> Nil {
  case value {
    Some(text) -> set_environment_variable("DREAM_TEST_COVERAGE", text)
    None -> unset_environment_variable("DREAM_TEST_COVERAGE")
  }
}

fn received_texts(
  subject: Subject(String),
  texts: List(String),
) -> List(String) {
  case receive(subject, 0) {
    Ok(text) -> received_texts(subject, [text, ..texts])
    Error(Nil) -> reverse(texts)
  }
}

fn table() -> String {
  "\nCoverage\n"
  <> "File                                             Lines  Cover\n"
  <> "test/coverage_fixtures/coverage_fixture_ffi.erl  0/1    0.0%\n"
  <> "test/coverage_fixtures/nested/deep.gleam         0/1    0.0%\n"
  <> "test/coverage_fixtures/sample.gleam              2/4    50.0%\n"
  <> "Total                                            2/6    33.3%\n"
}

fn below_minimum() -> String {
  "\nCoverage failed\n"
  <> "  Coverage 33.3% is below the minimum 50.0% (needs 1 more line).\n"
  <> "  Reason: 2 of 6 executable lines ran, and the minimum needs 3.\n"
  <> "  Fix: add tests for the lines that did not run (coverage.show_missing() lists them), or lower coverage.minimum_percent(...).\n"
  <> "\n"
}

fn below_minimum_per_file() -> String {
  "\nCoverage failed\n"
  <> "  Coverage of 2 files is below the per-file minimum 50.0%:\n"
  <> "    test/coverage_fixtures/coverage_fixture_ffi.erl 0.0%, 0 of 1 lines ran (needs 1 more line)\n"
  <> "    test/coverage_fixtures/nested/deep.gleam 0.0%, 0 of 1 lines ran (needs 1 more line)\n"
  <> "  Reason: coverage.minimum_percent_per_file(...) needs each measured file to reach the minimum, and too few executable lines ran in these files.\n"
  <> "  Fix: add tests for the lines that did not run in these files (coverage.show_missing() lists them), or lower coverage.minimum_percent_per_file(...).\n"
  <> "\n"
}

fn reporter_crash() -> String {
  "\nResults reporter failed\n"
  <> "  The Custom results reporter at position 1 in runner.results_reporters crashed: error:custom_render_crashed\n"
  <> "  Reason: its render function crashed, so this reporter wrote no report.\n"
  <> "  Fix: make the render function return a String for every RunReport.\n"
  <> "\n"
}

fn below_minimum_exit_line() -> String {
  "Tests: 1 passed. Exit status 1, because coverage is below the minimum.\n"
}
