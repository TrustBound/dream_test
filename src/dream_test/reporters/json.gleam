//// JSON test reporter for dream_test.
////
//// This reporter outputs test results as JSON for CI/CD integration,
//// test aggregation, and tooling.
////
//// The JSON object includes:
////
//// - `version`: schema version
//// - `timestamp_ms`: when the report was created
//// - `duration_ms`: total duration (sum of test durations)
//// - `system`: `os`, `otp_version`, and `gleam_stdlib_version`, the
////   version of the `gleam_stdlib` package that the tests run with, or
////   `"unknown"` when the `gleam_stdlib` application is not loaded. The
////   report does not give the version of the Gleam compiler, because the
////   compiled code does not record it.
//// - `summary`: counts by status (`total`, `passed`, `failed`, `skipped`,
////   `pending`, `timed_out`, `setup_failed`), `teardown_failed`, the
////   number of teardown hooks that failed, and `setup_stopped`, the number
////   of setups whose process stopped
//// - `tests`: per-test details (name, full_name, only_path, run_alone,
////   status, duration_ms, tags, kind, failures). `only_path` is the path
////   of the test for `gleam test -- --only`, and `run_alone` is the
////   command that runs only this test. `kind` is `"unit"` or `"gherkin:<scenario id>"`. The
////   scenario id ends with a number that is unique in the run and changes
////   from run to run, so do not compare `kind` of a Gherkin test between
////   runs: use `full_name`. Only a Gherkin test has `feature` and `rule`,
////   after `kind`. `feature` is the name of its Feature, for example
////   `"Cart"`, or `null` for a scenario in no Feature group (the scenarios
////   of `steps.Scenarios`). `rule` is the name of its Rule group, for
////   example `"Rule: Stock"`, or `null` for a scenario outside a Rule.
//// - `hook_failures`: one object for each teardown hook that failed
////   and each setup that stopped, in the order that they happened. Each object
////   has `kind`, `hook`, `path` and `message`:
////   - `kind` `"teardown_failed"`: a teardown hook failed. `hook` is
////     `"after_each_test"`, `"after_each"`, `"after_all"`,
////     `"after_each_suite"`, `"after_all_suites"` or `"context teardown"`
////     (the teardown of a tree with a context setup). `path` is a list of
////     names: the group names from the top, and the test name last for
////     a per-test hook. It is the full test name for `after_each` and
////     `after_each_test`, the group path for `after_all`, the suite name
////     for `after_each_suite`, the group path of the tree for
////     `context teardown`, and `[]` for `after_all_suites`. `message` is
////     the error message or the crash text.
////   - `kind` `"setup_stopped"`: the process that keeps a setup alive
////     exited while its tests ran. `hook` is the setup hook:
////     `"before_all"`, `"before_each_suite"`, `"before_all_suites"` or
////     `"context setup"`. `path` is the group path for `before_all`, the
////     suite name for `before_each_suite`, the group path of the tree for
////     `context setup`, `[]` for `before_all_suites`. `message` is the
////     exit reason of the process. Only this kind has `not_run`: the
////     tests that had not started when the setup stopped, so they were
////     not run. Each one is its `full_name` list, as in `tests`.
////
//// The schema version is `"2.0"`. Version `"1.0"` had no `teardown_failed`
//// or `setup_stopped` count and no `hook_failures` list: a failed teardown hook was a
//// test with a name such as `<after_all>` in `tests`.
////
//// ## Usage
////
//// ### Print a JSON report at the end of the run <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/reporters/json/module.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/matchers.{succeed}
//// import dream_test/reporters/json
//// import dream_test/reporters/progress
//// import dream_test/runner.{
////   exit_on_failure, progress_reporter, results_reporters, run,
//// }
//// import dream_test/suite.{type TestSuite}
//// import dream_test/types.{type RunReport}
//// import dream_test/unit.{describe, it}
////
//// pub fn tests() -> TestSuite {
////   describe("JSON Reporter", [
////     it("outputs JSON format", fn() {
////       // The json reporter prints machine-readable JSON at the end of the run.
////       Ok(succeed())
////     }),
////     it("includes test metadata", fn() {
////       // JSON output includes name, full_name, status, duration, tags
////       Ok(succeed())
////     }),
////   ])
//// }
////
//// pub fn main() -> RunReport {
////   runner.new([tests()])
////   |> progress_reporter(progress.new())
////   |> results_reporters([json.new()])
////   |> exit_on_failure()
////   |> run()
//// }
//// ```

import dream_test/internal/only
import dream_test/reporters/summary
import dream_test/reporters/types as reporter_types
import dream_test/types.{
  type AssertionFailure, type FailurePayload, type HookFailure, type RunReport,
  type Status, type TestKind, type TestResult, BooleanFailure, CollectionFailure,
  ComparisonFailure, CustomMatcherFailure, EqualityFailure, Failed,
  GherkinScenario, OptionFailure, Passed, Pending, ResultFailure, SetupFailed,
  SetupStopped, Skipped, SnapshotFailure, StepFailure, StringMatchFailure,
  TeardownFailed, TimedOut, Unit,
}
import gleam/json.{type Json}
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string

// ============================================================================
// Public API
// ============================================================================

/// Create a JSON results reporter (printed at the end of the run).
///
/// ## Example
///
/// ### Print the JSON report at the end of the run <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/reporters/json/new.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/reporters/json
/// import dream_test/runner.{results_reporters, run}
/// import dream_test/types.{type RunReport}
/// import dream_test/unit.{describe, it}
///
/// pub fn main() -> RunReport {
///   runner.new([
///     describe("Cart", [
///       it("starts empty", fn() { Ok(succeed()) }),
///     ]),
///   ])
///   |> results_reporters([json.new()])
///   |> run()
/// }
/// ```
pub fn new() -> reporter_types.ResultsReporter {
  reporter_types.Json(reporter_types.JsonReporterConfig(pretty: False))
}

/// Enable pretty-printed JSON output.
///
/// ## Example
///
/// ### Print pretty JSON at the end of the run <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/reporters/json/pretty.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/reporters/json.{pretty}
/// import dream_test/runner.{results_reporters, run}
/// import dream_test/types.{type RunReport}
/// import dream_test/unit.{describe, it}
///
/// pub fn main() -> RunReport {
///   runner.new([
///     describe("Cart", [
///       it("starts empty", fn() { Ok(succeed()) }),
///     ]),
///   ])
///   |> results_reporters([json.new() |> pretty()])
///   |> run()
/// }
/// ```
pub fn pretty(
  reporter reporter: reporter_types.ResultsReporter,
) -> reporter_types.ResultsReporter {
  case reporter {
    reporter_types.Json(_config) ->
      reporter_types.Json(reporter_types.JsonReporterConfig(pretty: True))
    other -> other
  }
}

/// Render JSON output for a completed run.
///
/// ## Example
///
/// ### Render a report as compact JSON <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/reporters/json/render.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/reporters/json.{render}
/// import dream_test/reporters/types.{JsonReporterConfig} as _
/// import dream_test/types.{type RunReport}
///
/// pub fn render_compact_json(report: RunReport) -> String {
///   render(config: JsonReporterConfig(pretty: False), report: report)
/// }
/// ```
pub fn render(
  config config: reporter_types.JsonReporterConfig,
  report report: RunReport,
) -> String {
  let reporter_types.JsonReporterConfig(pretty: pretty) = config
  case pretty {
    True -> format_pretty(report)
    False -> format(report)
  }
}

/// Format test results as a compact JSON string.
///
/// Returns the JSON on one line, with a newline at the end.
///
/// ## Parameters
///
/// - `report`: The run report to encode into the JSON report
///
/// ## Returns
///
/// A compact JSON string: one line, with a newline at the end.
///
/// ## Example
///
/// ### Format a report as JSON <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/reporters/json/format.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/reporters/json.{format}
/// import dream_test/runner.{new, run}
/// import dream_test/suite.{type TestSuite}
/// import dream_test/unit.{describe, it}
///
/// pub fn example_suite() -> TestSuite {
///   describe("Example Suite", [
///     it("passes", fn() { Ok(succeed()) }),
///   ])
/// }
///
/// pub fn main() -> String {
///   let report = new([example_suite()]) |> run()
///   format(report)
/// }
/// ```
///
pub fn format(report report: RunReport) -> String {
  build_report_json(report)
  |> json.to_string
  <> "\n"
}

/// Format test results as pretty-printed JSON.
///
/// Returns an indented, human-readable JSON string with 2-space indentation.
///
/// ## Parameters
///
/// - `report`: The run report to encode into the JSON report
///
/// ## Returns
///
/// A pretty-printed JSON string with 2-space indentation and a newline at
/// the end.
///
/// ## Example
///
/// ### Format a report as indented JSON <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/reporters/json/format_pretty.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/reporters/json.{format_pretty}
/// import dream_test/runner.{new, run}
/// import dream_test/suite.{type TestSuite}
/// import dream_test/unit.{describe, it}
///
/// pub fn example_suite() -> TestSuite {
///   describe("Example Suite", [
///     it("passes", fn() { Ok(succeed()) }),
///   ])
/// }
///
/// pub fn main() -> String {
///   let report = new([example_suite()]) |> run()
///   format_pretty(report)
/// }
/// ```
///
pub fn format_pretty(report report: RunReport) -> String {
  build_report_json(report)
  |> json.to_string
  |> prettify_json
  <> "\n"
}

/// Print test results as JSON using a provided writer function.
///
/// This is the main entry point for JSON reporting. The writer function
/// receives the JSON string and can print it, log it, or write it to a file.
///
/// ## Parameters
///
/// - `report`: The run report to encode and write
/// - `write`: Output sink for the JSON string (for example `io.print`)
///
/// ## Returns
///
/// Returns the input `report` unchanged, enabling pipeline composition.
///
/// ## Example
///
/// ### Print a report as JSON <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/reporters/json/report.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/reporters/json
/// import dream_test/runner.{new, run}
/// import dream_test/suite.{type TestSuite}
/// import dream_test/types.{type RunReport}
/// import dream_test/unit.{describe, it}
/// import gleam/io.{print}
///
/// pub fn example_suite() -> TestSuite {
///   describe("Example Suite", [
///     it("passes", fn() { Ok(succeed()) }),
///   ])
/// }
///
/// pub fn main() -> RunReport {
///   let report = new([example_suite()]) |> run()
///   report |> json.report(print)
/// }
/// ```
pub fn report(
  report report: RunReport,
  write write: fn(String) -> Nil,
) -> RunReport {
  write(format(report))
  report
}

/// Print test results as pretty-printed JSON using a provided writer function.
///
/// Same as `report` but with indented, human-readable output.
///
/// ## Parameters
///
/// - `report`: The run report to encode and write
/// - `write`: Output sink for the JSON string (for example `io.print`)
///
/// ## Returns
///
/// Returns the input `report` unchanged, enabling pipeline composition.
///
/// ## Example
///
/// ### Print a report as indented JSON <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/reporters/json/report_pretty.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/reporters/json.{report_pretty}
/// import dream_test/runner.{new, run}
/// import dream_test/suite.{type TestSuite}
/// import dream_test/types.{type RunReport}
/// import dream_test/unit.{describe, it}
/// import gleam/io.{print}
///
/// pub fn example_suite() -> TestSuite {
///   describe("Example Suite", [
///     it("passes", fn() { Ok(succeed()) }),
///   ])
/// }
///
/// pub fn main() -> RunReport {
///   let report = new([example_suite()]) |> run()
///   report |> report_pretty(print)
/// }
/// ```
///
pub fn report_pretty(
  report report: RunReport,
  write write: fn(String) -> Nil,
) -> RunReport {
  write(format_pretty(report))
  report
}

// ============================================================================
// JSON Building
// ============================================================================

fn build_report_json(report: RunReport) -> Json {
  let counts = summary.count(report)

  json.object([
    #("version", json.string("2.0")),
    #("timestamp_ms", json.int(get_timestamp_ms())),
    #("duration_ms", json.int(counts.duration_ms)),
    #("system", build_system_json()),
    #("summary", build_summary_json(counts)),
    #("tests", json.array(types.report_tests(report), build_test_json)),
    #(
      "hook_failures",
      json.array(types.report_hook_failures(report), build_hook_failure_json),
    ),
  ])
}

fn build_system_json() -> Json {
  json.object([
    #("os", json.string(get_os())),
    #("otp_version", json.string(get_otp_version())),
    #("gleam_stdlib_version", json.string(get_gleam_stdlib_version())),
  ])
}

fn build_summary_json(counts: summary.Counts) -> Json {
  json.object([
    #("total", json.int(counts.run)),
    #("passed", json.int(counts.passed)),
    #("failed", json.int(counts.failed)),
    #("skipped", json.int(counts.skipped)),
    #("pending", json.int(counts.pending)),
    #("timed_out", json.int(counts.timed_out)),
    #("setup_failed", json.int(counts.setup_failed)),
    #("teardown_failed", json.int(counts.teardown_failed)),
    #("setup_stopped", json.int(counts.setup_stopped)),
  ])
}

fn build_hook_failure_json(failure: HookFailure) -> Json {
  case failure {
    TeardownFailed(hook: hook, path: path, message: message) ->
      json.object(hook_failure_fields(
        "teardown_failed",
        types.teardown_hook_name(hook),
        path,
        message,
      ))
    SetupStopped(setup: setup, path: path, reason: reason, not_run: not_run) ->
      json.object(
        list.append(
          hook_failure_fields(
            "setup_stopped",
            types.setup_hook_name(setup),
            path,
            reason,
          ),
          [#("not_run", json.array(not_run, full_name_json))],
        ),
      )
  }
}

fn full_name_json(full_name: List(String)) -> Json {
  json.array(full_name, json.string)
}

fn hook_failure_fields(
  kind: String,
  hook: String,
  path: List(String),
  message: String,
) -> List(#(String, Json)) {
  [
    #("kind", json.string(kind)),
    #("hook", json.string(hook)),
    #("path", json.array(path, json.string)),
    #("message", json.string(message)),
  ]
}

fn build_test_json(result: TestResult) -> Json {
  let names = types.full_name(result.groups, result.name)
  json.object(
    list.flatten([
      [
        #("name", json.string(result.name)),
        #("full_name", json.array(names, json.string)),
        #("only_path", json.string(only.path(names))),
        #("run_alone", json.string(only.command(names))),
        #("status", json.string(status_to_string(result.status))),
        #("duration_ms", json.int(result.duration_ms)),
        #("tags", json.array(result.tags, json.string)),
        #("kind", json.string(kind_to_string(result.kind))),
      ],
      gherkin_fields(result.kind),
      [#("failures", json.array(result.failures, build_failure_json))],
    ]),
  )
}

/// Only a Gherkin scenario has `feature` and `rule`: the name of its
/// Feature, or `null` for a scenario in no Feature group, and the name of
/// its Rule group, or `null` for a scenario outside a Rule.
fn gherkin_fields(kind: TestKind) -> List(#(String, Json)) {
  case kind {
    GherkinScenario(feature: feature, rule: rule, ..) -> [
      #("feature", json.nullable(feature, json.string)),
      #("rule", json.nullable(rule, json.string)),
    ]
    _ -> []
  }
}

fn build_failure_json(failure: AssertionFailure) -> Json {
  let base_fields = [
    #("operator", json.string(failure.operator)),
    #("message", json.string(failure.message)),
  ]

  let payload_fields = build_payload_fields(failure.payload)
  json.object(list.append(base_fields, payload_fields))
}

fn build_payload_fields(
  payload: Option(FailurePayload),
) -> List(#(String, Json)) {
  case payload {
    None -> []
    Some(EqualityFailure(actual, expected)) -> [
      #("expected", json.string(expected)),
      #("actual", json.string(actual)),
    ]
    Some(BooleanFailure(actual, expected)) -> [
      #("expected", json.bool(expected)),
      #("actual", json.bool(actual)),
    ]
    Some(OptionFailure(actual, expected_some)) -> [
      #("expected_some", json.bool(expected_some)),
      #("actual", json.string(actual)),
    ]
    Some(ResultFailure(actual, expected_ok)) -> [
      #("expected_ok", json.bool(expected_ok)),
      #("actual", json.string(actual)),
    ]
    Some(CollectionFailure(actual, expected, operation)) -> [
      #("expected", json.string(expected)),
      #("actual", json.string(actual)),
      #("operation", json.string(operation)),
    ]
    Some(ComparisonFailure(actual, expected, operator)) -> [
      #("expected", json.string(expected)),
      #("actual", json.string(actual)),
      #("comparison_operator", json.string(operator)),
    ]
    Some(StringMatchFailure(actual, pattern, operation)) -> [
      #("pattern", json.string(pattern)),
      #("actual", json.string(actual)),
      #("operation", json.string(operation)),
    ]
    Some(SnapshotFailure(actual, expected, snapshot_path, is_missing)) -> [
      #("expected", json.string(expected)),
      #("actual", json.string(actual)),
      #("snapshot_path", json.string(snapshot_path)),
      #("is_missing", json.bool(is_missing)),
    ]
    Some(CustomMatcherFailure(actual, description)) -> [
      #("actual", json.string(actual)),
      #("description", json.string(description)),
    ]
    Some(StepFailure(keyword:, text:, file:, line:, cause:)) -> [
      #(
        "step",
        json.object([
          #("keyword", json.string(keyword)),
          #("text", json.string(text)),
          #("file", json.nullable(file, json.string)),
          #("line", json.nullable(line, json.int)),
        ]),
      ),
      ..build_payload_fields(cause)
    ]
  }
}

// ============================================================================
// Helpers
// ============================================================================

fn status_to_string(status: Status) -> String {
  case status {
    Passed -> "passed"
    Failed -> "failed"
    Skipped -> "skipped"
    Pending -> "pending"
    TimedOut -> "timed_out"
    SetupFailed -> "setup_failed"
  }
}

fn kind_to_string(kind: TestKind) -> String {
  case kind {
    Unit -> "unit"
    GherkinScenario(scenario_id: id, ..) -> "gherkin:" <> id
  }
}

// ============================================================================
// JSON Pretty Printing
// ============================================================================

fn prettify_json(input: String) -> String {
  prettify_chars(codepoint_strings(input), 0, False, "")
}

/// The code points of `input`, each one as a string. Graphemes would join
/// a quote with a combining mark after it, so the quote would not open or
/// close the JSON string.
fn codepoint_strings(input: String) -> List(String) {
  list.map(string.to_utf_codepoints(input), codepoint_string)
}

fn codepoint_string(codepoint: UtfCodepoint) -> String {
  string.from_utf_codepoints([codepoint])
}

fn prettify_chars(
  chars: List(String),
  indent: Int,
  in_string: Bool,
  acc: String,
) -> String {
  case chars {
    [] -> acc
    ["\\", escaped, ..rest] if in_string ->
      prettify_chars(rest, indent, True, acc <> "\\" <> escaped)
    ["\"", ..rest] -> prettify_chars(rest, indent, !in_string, acc <> "\"")
    [char, ..rest] if in_string ->
      prettify_chars(rest, indent, True, acc <> char)
    ["{", ..rest] -> {
      let new_indent = indent + 2
      prettify_chars(
        rest,
        new_indent,
        False,
        acc <> "{\n" <> spaces(new_indent),
      )
    }
    ["}", ..rest] -> {
      let new_indent = indent - 2
      prettify_chars(
        rest,
        new_indent,
        False,
        acc <> "\n" <> spaces(new_indent) <> "}",
      )
    }
    ["[", "]", ..rest] -> prettify_chars(rest, indent, False, acc <> "[]")
    ["[", ..rest] -> {
      let new_indent = indent + 2
      prettify_chars(
        rest,
        new_indent,
        False,
        acc <> "[\n" <> spaces(new_indent),
      )
    }
    ["]", ..rest] -> {
      let new_indent = indent - 2
      prettify_chars(
        rest,
        new_indent,
        False,
        acc <> "\n" <> spaces(new_indent) <> "]",
      )
    }
    [",", ..rest] ->
      prettify_chars(rest, indent, False, acc <> ",\n" <> spaces(indent))
    [":", ..rest] -> prettify_chars(rest, indent, False, acc <> ": ")
    [char, ..rest] -> prettify_chars(rest, indent, False, acc <> char)
  }
}

fn spaces(count: Int) -> String {
  string.repeat(" ", count)
}

// ============================================================================
// FFI
// ============================================================================

@external(erlang, "dream_test_reporter_json_ffi", "get_os")
fn get_os() -> String

@external(erlang, "dream_test_reporter_json_ffi", "get_otp_version")
fn get_otp_version() -> String

@external(erlang, "dream_test_reporter_json_ffi", "get_gleam_stdlib_version")
fn get_gleam_stdlib_version() -> String

@external(erlang, "dream_test_reporter_json_ffi", "get_timestamp_ms")
fn get_timestamp_ms() -> Int
