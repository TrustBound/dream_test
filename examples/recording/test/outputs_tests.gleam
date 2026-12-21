//// Compares the outputs that the guides show, under `test/outputs/`, with
//// the real reports of the suites in playback mode. The times differ from
//// run to run, so the check leaves them out of both texts.

import dream_test/file.{error_to_string}
import dream_test/matchers.{be_equal, contain_string, or_fail_with, should}
import dream_test/parallel.{type ParallelConfig, ParallelConfig}
import dream_test/reporters/bdd
import dream_test/reporters/types.{BddFull, BddReporterConfig} as _
import dream_test/runner.{
  type RunBuilder, add_suites_with_config, new, run, silent,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}
import envoy.{get, set, unset}
import gleam/list.{try_map}
import gleam/result.{map_error, try, unwrap}
import gleam/string.{
  append, concat, contains, drop_start, ends_with, join, lowercase, reverse,
  split, split_once, starts_with,
}
import recorded_http/alerts_tests
import recorded_http/forecast_tests
import recorded_http/miss_tests as http_miss_tests
import recorded_queries/miss_tests as query_miss_tests
import recorded_queries/tasks_tests
import simplifile.{describe_error, read_directory}

pub fn tests() -> TestSuite {
  describe("The outputs in the guides", [
    it("shows the report of the HTTP suites", fn() {
      new([forecast_tests.tests(), alerts_tests.tests()])
      |> matches_output("http_playback")
    }),
    it("shows the report of a request with no recording", fn() {
      new([http_miss_tests.tests()])
      |> matches_output("http_miss")
    }),
    it("shows the report of the task suite", fn() {
      new([])
      |> add_suites_with_config(one_at_a_time(), [tasks_tests.tests()])
      |> matches_output("queries_playback")
    }),
    it("shows the report of a query with no recording", fn() {
      new([query_miss_tests.tests()])
      |> matches_output("queries_miss")
    }),
    it("keeps the token out of the HTTP recordings", fn() {
      use text <- try(all_http_recordings())
      #(
        contains(lowercase(text), "authorization"),
        contains(text, "test-token"),
      )
      |> should
      |> be_equal(#(False, False))
      |> or_fail_with("no HTTP recording should hold the token")
    }),
    it("keeps the share tokens out of the query recording", fn() {
      file.read("test/recordings/queries/tasks.json")
      |> map_error(error_to_string)
      |> unwrap("")
      |> should
      |> contain_string("{\"tuple\":[\"[hidden]\"]}")
      |> or_fail_with("the recording should hold [hidden] for the token")
    }),
    it("shows the recording of the Oslo forecast", fn() {
      // The recorder writes no newline at the end of the file
      use recording <- try(read_text(
        "test/recordings/http/GET_localhost__v1_forecast_oslo_e37e6826285e2b49.json",
      ))
      use expected <- try(read_text("test/outputs/http_oslo_recording.txt"))
      recording
      |> append("\n")
      |> should
      |> be_equal(expected)
      |> or_fail_with("the output should be the recording file")
    }),
    it("shows the report of the Forecast suite in playback", fn() {
      new([forecast_tests.tests()])
      |> matches_output("forecast_playback")
    }),
  ])
}

/// Runs the Forecast suite live, as `RECORDER_MODE=passthrough gleam test`
/// does: the requests go to the mock server, and the recorder writes
/// nothing. The variable is the same for the whole BEAM, so this suite runs
/// after the other suites, and gives the variable its old value again.
pub fn live_tests() -> TestSuite {
  describe("The live run in the guides", [
    it("shows the report of the Forecast suite in a live run", fn() {
      let old_mode = get("RECORDER_MODE")
      set("RECORDER_MODE", "passthrough")
      let builder = new([forecast_tests.tests()])
      let report = report_text(builder)
      restore_mode(old_mode)
      use expected <- try(read_text("test/outputs/forecast_live.txt"))
      report
      |> should
      |> be_equal(without_times(expected))
      |> or_fail_with("the report should match test/outputs/forecast_live.txt")
    }),
  ])
}

/// Runs the suites with no output, and gives the report as `bdd.new()`
/// prints it, with no color and with the times left out (see
/// `without_times`).
pub fn report_text(builder: RunBuilder) -> String {
  builder
  |> silent()
  |> run()
  |> render
  |> without_times
}

/// The report with the times left out, so that two runs give the same
/// text: the time of each test, such as ` (12ms)`, goes away, and the time
/// of the summary line, such as `in 31ms`, becomes `in <time>`.
pub fn without_times(report: String) -> String {
  report
  |> split("\n")
  |> list.map(line_without_time)
  |> join("\n")
}

fn restore_mode(old_mode: Result(String, Nil)) -> Nil {
  case old_mode {
    Ok(text) -> set("RECORDER_MODE", text)
    Error(Nil) -> unset("RECORDER_MODE")
  }
}

fn read_text(path: String) -> Result(String, String) {
  file.read(path) |> map_error(error_to_string)
}

fn one_at_a_time() -> ParallelConfig {
  ParallelConfig(max_concurrency: 1, default_timeout_ms: 10_000)
}

/// Compares the report of the suites with `test/outputs/<name>.txt`.
fn matches_output(builder: RunBuilder, name: String) {
  let report = report_text(builder)
  use expected <- try(
    file.read("test/outputs/" <> name <> ".txt")
    |> map_error(error_to_string),
  )
  report
  |> should
  |> be_equal(without_times(expected))
  |> or_fail_with("the report should match test/outputs/" <> name <> ".txt")
}

fn render(report: RunReport) -> String {
  bdd.render(
    config: BddReporterConfig(color: False, mode: BddFull),
    report: report,
  )
}

fn line_without_time(line: String) -> String {
  case starts_with(line, "Summary: "), split_once(line, " in ") {
    True, Ok(#(counts, _time)) -> counts <> " in <time>"
    _, _ -> without_test_time(line)
  }
}

/// A test line ends with its time in brackets, such as ` (12ms)` or
/// ` (1.2s)`, when the test took 1ms or more.
fn without_test_time(line: String) -> String {
  case ends_with(line, ")") {
    False -> line
    True ->
      case split_once(reverse(line), "( ") {
        Ok(#(reversed_time, reversed_rest)) ->
          case is_time(reverse(drop_start(reversed_time, 1))) {
            True -> reverse(reversed_rest)
            False -> line
          }
        Error(Nil) -> line
      }
  }
}

/// A time as `timing.format_duration_ms` writes it: `12ms`, `1.2s`,
/// `2m 5s` or `1h 3m`.
fn is_time(text: String) -> Bool {
  let starts_with_digit = case string.first(text) {
    Ok(first) -> contains("0123456789", first)
    Error(Nil) -> False
  }
  starts_with_digit
  && { ends_with(text, "ms") || ends_with(text, "s") || ends_with(text, "m") }
}

fn all_http_recordings() -> Result(String, String) {
  let directory = "test/recordings/http"
  use names <- try(
    read_directory(directory)
    |> map_error(describe_error),
  )
  names
  |> try_map(fn(name) {
    simplifile.read(directory <> "/" <> name)
    |> map_error(describe_error)
  })
  |> result.map(concat)
}
