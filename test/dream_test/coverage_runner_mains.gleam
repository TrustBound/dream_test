//// Test mains for test/dream_test/runner_coverage_test.gleam.
////
//// Each function runs the dream_test runner with coverage on the fixture
//// modules in test/coverage_fixtures. The tests call them in a new `erl`
//// process, so they can check the real output and exit status.

import coverage_fixtures/nested/deep.{answer}
import coverage_fixtures/sample.{classify}
import dream_test/coverage.{
  add_lcov_source, color, exclude, omit_complete_files, omit_lcov,
  omit_with_reason, require_exclusion_reasons, set_minimum_percent,
  set_minimum_percent_per_file, set_show_missing, set_source_directory,
  sort_by_coverage,
}
import dream_test/coverage_fixture_server.{lcov_path}
import dream_test/file.{delete, error_to_string}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd
import dream_test/reporters/summary.{count}
import dream_test/reporters/types.{Custom} as _
import dream_test/runner.{
  add_after_all_suites, load_coverage_settings, run, set_exit_on_failure,
  set_results_reporters, silent,
}
import dream_test/types.{type RunReport, type SuiteInfo}
import dream_test/unit.{before_all, describe, it}
import gleam/int.{to_string}
import gleam/io.{println}
import gleam/list.{reverse}
import gleam/result.{map_error}

/// A port to a server that runs in its own `erl` process.
type ServerPort

pub fn passing_run_with_missing_lines() -> Nil {
  let _ =
    runner.new([fixture_tests()])
    |> runner.coverage(fixture_coverage() |> set_show_missing())
    |> set_exit_on_failure()
    |> run()
  Nil
}

pub fn below_minimum_with_exit_on_failure() -> Nil {
  let _ =
    runner.new([fixture_tests()])
    |> runner.coverage(fixture_coverage() |> set_minimum_percent(50.0))
    |> set_exit_on_failure()
    |> run()
  Nil
}

pub fn below_minimum_without_exit_on_failure() -> Nil {
  let _ =
    runner.new([fixture_tests()])
    |> runner.coverage(fixture_coverage() |> set_minimum_percent(50.0))
    |> run()
  Nil
}

pub fn below_minimum_per_file_with_exit_on_failure() -> Nil {
  let _ =
    runner.new([fixture_tests()])
    |> runner.coverage(fixture_coverage() |> set_minimum_percent_per_file(50.0))
    |> set_exit_on_failure()
    |> run()
  Nil
}

pub fn below_both_minimums_with_exit_on_failure() -> Nil {
  let _ =
    runner.new([fixture_tests()])
    |> runner.coverage(
      fixture_coverage()
      |> set_minimum_percent(50.0)
      |> set_minimum_percent_per_file(50.0),
    )
    |> set_exit_on_failure()
    |> run()
  Nil
}

pub fn missing_source_directory_with_exit_on_failure() -> Nil {
  let _ =
    runner.new([fixture_tests()])
    |> runner.coverage(
      coverage.new()
      |> set_source_directory("test/no_such_coverage_directory"),
    )
    |> set_exit_on_failure()
    |> run()
  Nil
}

pub fn excluded_summary_without_show_excluded() -> Nil {
  let _ =
    runner.new([fixture_tests()])
    |> runner.coverage(
      coverage.new()
      |> set_source_directory("test/coverage_ignore_fixtures")
      |> omit_with_reason(
        pattern: "test/coverage_ignore_fixtures/ignored_function.gleam",
        reason: "only old callers use it",
      )
      |> omit_lcov(),
    )
    |> set_exit_on_failure()
    |> run()
  Nil
}

pub fn exclusion_without_reason_with_exit_on_failure() -> Nil {
  let _ =
    runner.new([fixture_tests()])
    |> runner.coverage(
      fixture_coverage()
      |> exclude("test/coverage_fixtures/nested/**")
      |> require_exclusion_reasons(),
    )
    |> set_exit_on_failure()
    |> run()
  Nil
}

pub fn table_options() -> Nil {
  let _ =
    runner.new([fixture_tests_with_deep()])
    |> runner.coverage(
      fixture_coverage()
      |> set_show_missing()
      |> set_minimum_percent(30.0)
      |> color()
      |> sort_by_coverage()
      |> omit_complete_files(),
    )
    |> set_exit_on_failure()
    |> run()
  Nil
}

pub fn coverage_from_environment_with_exit_on_failure() -> Nil {
  let _ =
    runner.new([fixture_tests()])
    |> load_coverage_settings(fixture_coverage())
    |> set_exit_on_failure()
    |> run()
  Nil
}

pub fn coverage_from_environment_without_exit_on_failure() -> Nil {
  let _ =
    runner.new([fixture_tests()])
    |> load_coverage_settings(fixture_coverage())
    |> run()
  Nil
}

/// The tests run no fixture code themselves. Every line that runs, runs in
/// the server, so the table shows the server's coverage from its LCOV file.
pub fn server_coverage_merged() -> Nil {
  let _ =
    runner.new([server_tests()])
    |> runner.coverage(
      fixture_coverage()
      |> set_show_missing()
      |> add_lcov_source(lcov_path()),
    )
    |> set_exit_on_failure()
    |> run()
  Nil
}

/// A run where every test passes and an `after_all_suites` hook fails,
/// with `exit_on_failure` and no coverage.
pub fn teardown_failure_with_exit_on_failure() -> Nil {
  let _ =
    runner.new([fixture_tests()])
    |> add_after_all_suites(fail_teardown)
    |> set_exit_on_failure()
    |> run()
  Nil
}

/// A run where a test fails, with `exit_on_failure`, and then a line that
/// writes a marker. The marker must not be written, because a failed run
/// ends the program inside `runner.run`.
pub fn failed_run_then_marker() -> Nil {
  let _ =
    runner.new([failing_tests()])
    |> set_exit_on_failure()
    |> run()
  println(after_run_marker)
}

/// A failed run with `exit_on_failure`, then a second run whose
/// `before_all` hook writes a marker. The second run must not start.
pub fn failed_run_then_second_run() -> Nil {
  let _ =
    runner.new([failing_tests()])
    |> set_exit_on_failure()
    |> run()
  let _ =
    runner.new([second_run_tests()])
    |> set_exit_on_failure()
    |> run()
  Nil
}

/// A failed run with a custom results reporter and `exit_on_failure`.
pub fn custom_reporter_failed_run_with_exit_on_failure() -> Nil {
  let _ =
    runner.new([failing_tests()])
    |> set_results_reporters([Custom(custom_report)])
    |> set_exit_on_failure()
    |> run()
  Nil
}

/// A run where every test passes but coverage is below the minimum, with
/// a custom results reporter and `exit_on_failure`.
pub fn custom_reporter_below_minimum_with_exit_on_failure() -> Nil {
  let _ =
    runner.new([fixture_tests()])
    |> set_results_reporters([Custom(custom_report)])
    |> runner.coverage(fixture_coverage() |> set_minimum_percent(50.0))
    |> set_exit_on_failure()
    |> run()
  Nil
}

/// A run where every test passes, with a custom results reporter that
/// crashes, a custom results reporter that works, coverage and
/// `exit_on_failure`.
pub fn crashing_custom_reporter_with_exit_on_failure() -> Nil {
  let _ =
    runner.new([fixture_tests()])
    |> set_results_reporters([
      Custom(crash_render),
      Custom(custom_report),
    ])
    |> runner.coverage(fixture_coverage())
    |> set_exit_on_failure()
    |> run()
  Nil
}

/// Like `crashing_custom_reporter_with_exit_on_failure`, but coverage is
/// also below the minimum.
pub fn crashing_custom_reporter_below_minimum_with_exit_on_failure() -> Nil {
  let _ =
    runner.new([fixture_tests()])
    |> set_results_reporters([
      Custom(crash_render),
      Custom(custom_report),
    ])
    |> runner.coverage(fixture_coverage() |> set_minimum_percent(50.0))
    |> set_exit_on_failure()
    |> run()
  Nil
}

/// A silent run where every test passes, with a BDD reporter, a custom
/// results reporter that writes text, and a custom results reporter that
/// crashes. Without `exit_on_failure`, the exit status stays 0.
pub fn silent_run_with_crashing_custom_reporter() -> Nil {
  let _ =
    runner.new([fixture_tests()])
    |> set_results_reporters([
      bdd.new(),
      Custom(custom_report),
      Custom(crash_render),
    ])
    |> silent()
    |> run()
  Nil
}

/// A render function for `reporter_types.Custom` that crashes with
/// `erlang:error(custom_render_crashed)`.
@external(erlang, "dream_test_reporter_test_ffi", "crash_render")
pub fn crash_render(report: RunReport) -> String

/// The text of the custom results reporter of the mains above.
pub fn custom_report(report: RunReport) -> String {
  let counts = count(report)
  "Custom report: "
  <> to_string(counts.passed)
  <> " passed, "
  <> to_string(counts.failed)
  <> " failed\n"
}

fn fixture_tests() {
  describe("fixture", [
    it("classifies a positive number", fn() {
      // Act
      let actual_value = classify(1)

      // Assert
      actual_value
      |> should
      |> match_equal("positive")
      |> require_match("expected positive")
    }),
  ])
}

fn fixture_coverage() {
  coverage.new()
  |> set_source_directory("test/coverage_fixtures")
  |> omit_lcov()
}

fn fixture_tests_with_deep() {
  describe("fixture", [
    it("classifies a positive number", fn() {
      // Act
      let actual_value = classify(1)

      // Assert
      actual_value
      |> should
      |> match_equal("positive")
      |> require_match("expected positive")
    }),
    it("gives the answer", fn() {
      // Act
      let actual_value = answer()

      // Assert
      actual_value
      |> should
      |> match_equal(42)
      |> require_match("expected 42")
    }),
  ])
}

@external(erlang, "dream_test_coverage_test_ffi", "start_server_in_new_vm")
fn start_server_in_new_vm(module: String, function: String) -> ServerPort

@external(erlang, "dream_test_coverage_test_ffi", "send_server_request")
fn send_server_request(
  server: ServerPort,
  request: String,
) -> Result(String, String)

@external(erlang, "dream_test_coverage_test_ffi", "wait_for_server_exit")
fn wait_for_server_exit(server: ServerPort) -> Int

/// Start the fixture server, send it two requests, stop it, and return the
/// replies and its exit status. The server writes its LCOV file when it
/// stops. The first request that fails stops the exchange, and its error
/// is the result: after a failed request the port of the server is closed,
/// so a later request cannot be sent.
fn exercise_fixture_server() -> Result(#(List(String), Int), String) {
  let server =
    start_server_in_new_vm("dream_test@coverage_fixture_server", "main")
  case send_server_requests(server, ["classify", "answer", "stop"], []) {
    Ok(replies) -> Ok(#(replies, wait_for_server_exit(server)))
    Error(error) -> Error(error)
  }
}

/// Send each request in order, and return the replies, or the error of the
/// first request that fails.
fn send_server_requests(
  server: ServerPort,
  requests: List(String),
  replies_in_reverse: List(String),
) -> Result(List(String), String) {
  case requests {
    [] -> Ok(reverse(replies_in_reverse))
    [request, ..rest] ->
      send_server_request_then_rest(server, request, rest, replies_in_reverse)
  }
}

fn send_server_request_then_rest(
  server: ServerPort,
  request: String,
  rest: List(String),
  replies_in_reverse: List(String),
) -> Result(List(String), String) {
  case send_server_request(server, request) {
    Ok(reply) ->
      send_server_requests(server, rest, [reply, ..replies_in_reverse])
    Error(error) -> Error(error)
  }
}

fn server_tests() {
  describe("fixture server", [
    before_all(fn() {
      delete(lcov_path())
      |> map_error(error_to_string)
    }),
    it("serves requests and writes its coverage when it stops", fn() {
      // Act
      let actual_value = exercise_fixture_server()

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(#(["positive", "42", "stopped"], 0)))
      |> require_match("expected the replies and exit status 0")
    }),
  ])
}

fn fail_teardown(_suites: List(SuiteInfo)) -> Result(Nil, String) {
  Error("the pool did not stop")
}

/// The text that the mains write after a failed run.
pub const after_run_marker = "the program went on after the failed run"

fn failing_tests() {
  describe("failing", [
    it("fails", fn() {
      // Act
      let actual_value = classify(1)

      // Assert
      actual_value
      |> should
      |> match_equal("negative")
      |> require_match("expected negative")
    }),
  ])
}

fn second_run_tests() {
  describe("second run", [
    before_all(write_after_run_marker),
    it("passes", fn() {
      // Act
      let actual_value = classify(1)

      // Assert
      actual_value
      |> should
      |> match_equal("positive")
      |> require_match("expected positive")
    }),
  ])
}

fn write_after_run_marker() -> Result(Nil, String) {
  Ok(println(after_run_marker))
}
