//// BDD-style test report formatting.
////
//// This module formats `TestResult` values in a hierarchical, spec-like layout
//// that mirrors your `describe` / `it` structure. It’s primarily used by
//// the end-of-run BDD results reporter (`runner.set_results_reporters([bdd.new()])`),
//// but it’s also useful directly when you want formatted output as a `String`
//// (e.g. snapshot tests) or when you’re formatting results incrementally in a
//// custom runner.

import dream_test/internal/reporting/lines.{
  format_continuation, get_margin_after,
}
import dream_test/reporters/ansi.{
  apply_if, bold, cyan, dim, green, magenta, red, yellow,
}
import dream_test/reporters/diff.{is_diff_useful}
import dream_test/reporters/gherkin.{format_scenarios, is_gherkin_result}
import dream_test/reporters/hook_failures.{format_in_color}
import dream_test/reporters/summary
import dream_test/reporters/types.{
  type BddOutputMode, type BddReporterConfig, type ResultsReporter, Bdd,
  BddFailuresOnly, BddFull, BddReporterConfig, BddSummaryOnly,
} as _
import dream_test/selection.{format_command}
import dream_test/timing.{format_duration_ms}
import dream_test/types.{
  type AssertionFailure, type FailurePayload, type RunReport, type Status,
  type TestResult, BooleanFailure, CollectionFailure, ComparisonFailure,
  CustomMatcherFailure, EqualityFailure, Failed, GherkinScenario, OptionFailure,
  Passed, Pending, ResultFailure, SetupFailed, Skipped, SnapshotFailure,
  StepFailure, StringMatchFailure, TimedOut, get_full_name, get_hook_failures,
  get_tests, is_failure,
}
import gleam/int.{to_string}
import gleam/list.{drop, length, partition, reverse, sort}
import gleam/option.{type Option, None, Some}
import gleam/order.{type Order, Eq, Gt, Lt}
import gleam/string.{compare, concat}

/// The result of formatting a single test result incrementally.
///
/// ## Fields
///
/// - `text`: The output to print for this test result (including any new suite/group headers)
/// - `new_path`: The describe/group path for this result. Pass this as `previous_path`
///   when formatting the next result.
pub type FormatIncrementalResult {
  /// Rendered output and the path to use for the next result.
  FormatIncrementalResult(text: String, new_path: List(String))
}

/// The result of formatting a single test result incrementally as separate parts.
///
/// ## Fields
///
/// - `headers`: Any new suite/group lines required for this result
/// - `test_line`: The test line (and any failure details) for this result
/// - `new_path`: The describe/group path for this result. Pass this as `previous_path`
///   when formatting the next result.
pub type FormatIncrementalPartsResult {
  /// Keep new headings separate from the test line for incremental output.
  FormatIncrementalPartsResult(
    headers: String,
    test_line: String,
    new_path: List(String),
  )
}

// ============================================================================
// Results reporter builder (end-of-run)
// ============================================================================

/// Create a BDD results reporter.
///
/// This reporter prints at the end of the run, using the traversal-ordered results
/// provided by the runner.
///
/// ## Example
///
/// ### Print the bdd report at the end of the run <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/reporters/bdd/new.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/reporters/bdd
/// import dream_test/runner.{run, set_results_reporters}
/// import dream_test/types.{type RunReport}
/// import dream_test/unit.{describe, it}
///
/// pub fn main() -> RunReport {
///   runner.new([
///     describe("Cart", [
///       it("starts empty", fn() {
///         // Act
///         let outcome = succeed()
///
///         // Assert
///         Ok(outcome)
///       }),
///     ]),
///   ])
///   |> set_results_reporters([bdd.new()])
///   |> run()
/// }
/// ```
pub fn new() -> ResultsReporter {
  Bdd(BddReporterConfig(color: False, mode: BddFull))
}

/// Enable ANSI color output for the BDD report.
///
/// ## Example
///
/// ### Print the bdd report in colour <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/reporters/bdd/color.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/reporters/bdd.{color}
/// import dream_test/runner.{run, set_results_reporters}
/// import dream_test/types.{type RunReport}
/// import dream_test/unit.{describe, it}
///
/// pub fn main() -> RunReport {
///   runner.new([
///     describe("Cart", [
///       it("starts empty", fn() {
///         // Act
///         let outcome = succeed()
///
///         // Assert
///         Ok(outcome)
///       }),
///     ]),
///   ])
///   |> set_results_reporters([bdd.new() |> color()])
///   |> run()
/// }
/// ```
pub fn color(reporter reporter: ResultsReporter) -> ResultsReporter {
  case reporter {
    Bdd(BddReporterConfig(color: _c, mode: mode)) ->
      Bdd(BddReporterConfig(color: True, mode: mode))
    other -> other
  }
}

/// Print only the summary line at the end of the run, after the
/// `Setup and teardown failures:` section when a teardown hook failed or
/// a setup stopped.
///
/// ## Example
///
/// ### Print only the summary line <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/reporters/bdd/summary_only.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/reporters/bdd.{set_summary_only}
/// import dream_test/runner.{run, set_results_reporters}
/// import dream_test/types.{type RunReport}
/// import dream_test/unit.{describe, it}
///
/// pub fn main() -> RunReport {
///   runner.new([
///     describe("Cart", [
///       it("starts empty", fn() {
///         // Act
///         let outcome = succeed()
///
///         // Assert
///         Ok(outcome)
///       }),
///       it("adds an item", fn() {
///         // Act
///         let outcome = succeed()
///
///         // Assert
///         Ok(outcome)
///       }),
///     ]),
///   ])
///   |> set_results_reporters([bdd.new() |> set_summary_only()])
///   |> run()
/// }
/// ```
pub fn set_summary_only(reporter reporter: ResultsReporter) -> ResultsReporter {
  case reporter {
    Bdd(BddReporterConfig(color: color, mode: _)) ->
      Bdd(BddReporterConfig(color: color, mode: BddSummaryOnly))
    other -> other
  }
}

/// Print only the failed tests, the setup and teardown failures section
/// (when there is one), and the summary line at the end of the run.
/// A failed test here is one with the status `Failed`, `TimedOut` or
/// `SetupFailed` (see `types.is_failure`).
///
/// ## Example
///
/// ### Print only the failed tests <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/reporters/bdd/failures_only.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should, succeed}
/// import dream_test/reporters/bdd.{set_failures_only}
/// import dream_test/runner.{run, set_results_reporters}
/// import dream_test/types.{type RunReport}
/// import dream_test/unit.{describe, it}
///
/// pub fn main() -> RunReport {
///   runner.new([
///     describe("Cart", [
///       it("starts empty", fn() {
///         // Act
///         let outcome = succeed()
///
///         // Assert
///         Ok(outcome)
///       }),
///       it("counts two items", fn() {
///         // Act
///         let actual_value = 1
///
///         // Assert
///         actual_value
///         |> should
///         |> match_equal(2)
///         |> require_match("expected two items")
///       }),
///     ]),
///   ])
///   |> set_results_reporters([bdd.new() |> set_failures_only()])
///   |> run()
/// }
/// ```
pub fn set_failures_only(
  reporter reporter: ResultsReporter,
) -> ResultsReporter {
  case reporter {
    Bdd(BddReporterConfig(color: color, mode: _)) ->
      Bdd(BddReporterConfig(color: color, mode: BddFailuresOnly))
    other -> other
  }
}

/// Render the end-of-run BDD output for a run report.
///
/// The output has the test results, then the failures (full mode), then a
/// `Setup and teardown failures:` section when a teardown hook failed or
/// a setup stopped (all modes), then the summary line.
///
/// ## Example
///
/// ### Render the summary line of a report <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/reporters/bdd/render.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/reporters/bdd.{render}
/// import dream_test/reporters/types.{BddReporterConfig, BddSummaryOnly} as _
/// import dream_test/types.{Passed, TestResult, Unit, run_report}
///
/// pub fn summary_of_one_passed_test() -> String {
///   let report =
///     run_report(
///       tests: [
///         TestResult(
///           name: "starts empty",
///           groups: ["Cart"],
///           status: Passed,
///           duration_ms: 3,
///           tags: [],
///           failures: [],
///           kind: Unit,
///         ),
///       ],
///       hook_failures: [],
///       reporter_crashes: [],
///     )
///   render(
///     config: BddReporterConfig(color: False, mode: BddSummaryOnly),
///     report: report,
///   )
/// }
/// ```
pub fn render(
  config config: BddReporterConfig,
  report report: RunReport,
) -> String {
  let BddReporterConfig(color: color, mode: mode) = config
  format_bdd_sections(color, mode, report)
}

/// Format test results as a BDD-style report string.
///
/// Returns the complete report including:
/// - Hierarchical test results with status markers
/// - Failure details with messages and diffs
/// - Summary line with counts
///
/// Gherkin tests are automatically formatted using the Gherkin reporter style.
///
/// Use this when you need the report as a string (e.g., for testing the
/// reporter itself or writing to a file).
///
/// ## Parameters
///
/// - `report`: The run report to format: the test results and the
///   hook failures
///
/// ## Returns
///
/// A single `String` containing the formatted report and trailing summary line.
///
/// ## Example
///
/// ### Format a report as text <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/reporters/bdd/format.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/reporters/bdd.{format}
/// import dream_test/types.{
///   type AssertionResult, type TestResult, Passed, TestResult, Unit, run_report,
/// }
///
/// pub fn passing_result() -> TestResult {
///   TestResult(
///     name: "passes",
///     groups: ["Example Suite"],
///     status: Passed,
///     duration_ms: 0,
///     tags: [],
///     failures: [],
///     kind: Unit,
///   )
/// }
///
/// pub fn report_lists_the_passing_test() -> Result(AssertionResult, String) {
///   let report =
///     format(
///       run_report(
///         tests: [passing_result()],
///         hook_failures: [],
///         reporter_crashes: [],
///       ),
///     )
///
///   report
///   |> should
///   |> match_equal(
///     "Example Suite\n  ✓ passes\n\nSummary: 1 run, 0 failed, 1 passed in 0ms\n",
///   )
///   |> require_match("expected the formatted report")
/// }
/// ```
///
pub fn format(report report: RunReport) -> String {
  // Split results by kind
  let #(gherkin_results, unit_results) = split_by_kind(get_tests(report))

  // Format each group with appropriate reporter
  let unit_text = format_unit_results(False, unit_results)
  let gherkin_text = format_scenarios(gherkin_results)

  // Combine with single summary
  let summary_text = summary.format(report)
  let teardown_text = format_teardown_section(False, report)
  concat([unit_text, gherkin_text, teardown_text, "\n", summary_text])
}

/// Print test results using a provided writer function.
///
/// This is the main entry point for most test runs. The writer function
/// receives the formatted report string and can print it, log it, or
/// handle it however needed.
///
/// ## Example
///
/// ### Write a report with a writer function <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/reporters/bdd/report.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/reporters/bdd.{report}
/// import dream_test/types.{
///   type AssertionResult, type TestResult, Passed, TestResult, Unit, run_report,
/// }
/// import gleam/erlang/process.{new_subject, receive, send}
/// import gleam/result.{replace_error, try}
///
/// pub fn passing_result() -> TestResult {
///   TestResult(
///     name: "passes",
///     groups: ["Example Suite"],
///     status: Passed,
///     duration_ms: 0,
///     tags: [],
///     failures: [],
///     kind: Unit,
///   )
/// }
///
/// pub fn report_writes_the_text() -> Result(AssertionResult, String) {
///   let subject = new_subject()
///   let _report =
///     report(
///       run_report(
///         tests: [passing_result()],
///         hook_failures: [],
///         reporter_crashes: [],
///       ),
///       send(subject, _),
///     )
///
///   use text <- try(
///     receive(subject, within: 100)
///     |> replace_error("expected the report to write its text"),
///   )
///
///   text
///   |> should
///   |> match_equal(
///     "Example Suite\n  ✓ passes\n\nSummary: 1 run, 0 failed, 1 passed in 0ms\n",
///   )
///   |> require_match("expected the written report")
/// }
/// ```
///
/// ## Parameters
///
/// - `report`: The run report from `runner.run`
/// - `write`: Function that handles the formatted output string
///
/// ## Returns
///
/// Returns the input report unchanged, enabling pipeline composition.
///
pub fn report(
  report report: RunReport,
  write write: fn(String) -> Nil,
) -> RunReport {
  write(format(report))
  report
}

/// Format a single test result as BDD output, suitable for streaming.
///
/// Call it with each `TestResult` as the test finishes, so that BDD output
/// can be printed as tests complete.
///
/// - `previous_path` should be the describe-path (all but the leaf test name)
///   of the previously printed result.
/// - Returns the formatted output for this result, and the updated
///   describe-path to use as `previous_path` for the next call.
///
/// ## Parameters
///
/// - `result`: The test result to format
/// - `previous_path`: The previous describe/group path (from the prior call)
///
/// ## Returns
///
/// A `FormatIncrementalResult` containing the text to print and the new
/// describe/group path to pass as `previous_path` for the next call.
///
/// ## Example
///
/// ### Get the describe path of a result <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/reporters/bdd/format_incremental.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/reporters/bdd.{FormatIncrementalResult, format_incremental}
/// import dream_test/types.{
///   type AssertionResult, type TestResult, Passed, TestResult, Unit,
/// }
///
/// pub fn passing_result() -> TestResult {
///   TestResult(
///     name: "passes",
///     groups: ["Example Suite"],
///     status: Passed,
///     duration_ms: 0,
///     tags: [],
///     failures: [],
///     kind: Unit,
///   )
/// }
///
/// pub fn new_path_is_the_describe_path() -> Result(AssertionResult, String) {
///   let FormatIncrementalResult(text: _text, new_path: new_path) =
///     format_incremental(passing_result(), [])
///
///   new_path
///   |> should
///   |> match_equal(["Example Suite"])
///   |> require_match("expected new_path to be the describe path")
/// }
/// ```
pub fn format_incremental(
  result result: TestResult,
  previous_path previous_path: List(String),
) -> FormatIncrementalResult {
  let text = format_one_result_with_test_indent(False, result, previous_path, 0)
  let new_path = result.groups
  FormatIncrementalResult(text: text, new_path: new_path)
}

/// Format a single test result as BDD output, allowing an extra indent level
/// for the test line.
///
/// ## Parameters
///
/// - `result`: The test result to format
/// - `previous_path`: The previous describe/group path (from the prior call)
/// - `extra_test_indent`: Additional indentation to apply to the test line
///
/// ## Returns
///
/// A `FormatIncrementalResult` containing the text to print and the new
/// describe/group path to pass as `previous_path` for the next call.
///
/// ## Example
///
/// ### Format one result as it finishes <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/reporters/bdd/format_incremental_with_test_indent.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/reporters/bdd.{
///   FormatIncrementalResult, format_incremental_with_test_indent,
/// }
/// import dream_test/types.{
///   type AssertionResult, type TestResult, Passed, TestResult, Unit,
/// }
///
/// pub fn passing_result() -> TestResult {
///   TestResult(
///     name: "passes",
///     groups: ["Example Suite"],
///     status: Passed,
///     duration_ms: 0,
///     tags: [],
///     failures: [],
///     kind: Unit,
///   )
/// }
///
/// pub fn first_result_prints_its_group() -> Result(AssertionResult, String) {
///   let result = passing_result()
///   let FormatIncrementalResult(text: text, new_path: _new_path) =
///     format_incremental_with_test_indent(result, [], 0)
///
///   text
///   |> should
///   |> match_equal("Example Suite\n  ✓ passes\n")
///   |> require_match("expected the incremental output")
/// }
/// ```
pub fn format_incremental_with_test_indent(
  result result: TestResult,
  previous_path previous_path: List(String),
  extra_test_indent extra_test_indent: Int,
) -> FormatIncrementalResult {
  let text =
    format_one_result_with_test_indent(
      False,
      result,
      previous_path,
      extra_test_indent,
    )
  let new_path = result.groups
  FormatIncrementalResult(text: text, new_path: new_path)
}

/// Format a single incremental result as two parts:
/// - `headers`: any new describe/group lines required for this result
/// - `test_line`: the test line (and any failure details)
///
/// This allows callers to insert additional lines (like lifecycle hooks)
/// between headers and the test line while maintaining correct ordering.
///
/// ## Parameters
///
/// - `result`: The test result to format
/// - `previous_path`: The previous describe/group path (from the prior call)
/// - `extra_test_indent`: Additional indentation to apply to the test line
///
/// ## Returns
///
/// A `FormatIncrementalPartsResult` containing:
/// - `headers`: any new describe/group lines required for this result
/// - `test_line`: the test line (and any failure details)
/// - `new_path`: the updated describe/group path to pass as `previous_path` for the next call
///
/// ## Example
///
/// ### Format the header and the test line apart <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/reporters/bdd/format_incremental_parts_with_test_indent.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/reporters/bdd.{
///   FormatIncrementalPartsResult, format_incremental_parts_with_test_indent,
/// }
/// import dream_test/types.{
///   type AssertionResult, type TestResult, Passed, TestResult, Unit,
/// }
///
/// pub fn passing_result() -> TestResult {
///   TestResult(
///     name: "passes",
///     groups: ["Example Suite"],
///     status: Passed,
///     duration_ms: 0,
///     tags: [],
///     failures: [],
///     kind: Unit,
///   )
/// }
///
/// pub fn parts_hold_the_header_and_the_test_line() -> Result(
///   AssertionResult,
///   String,
/// ) {
///   let result = passing_result()
///   let FormatIncrementalPartsResult(
///     headers: headers,
///     test_line: test_line,
///     new_path: _new_path,
///   ) = format_incremental_parts_with_test_indent(result, [], 0)
///
///   #(headers, test_line)
///   |> should
///   |> match_equal(#("Example Suite\n", "  ✓ passes\n"))
///   |> require_match("expected the incremental parts")
/// }
/// ```
pub fn format_incremental_parts_with_test_indent(
  result result: TestResult,
  previous_path previous_path: List(String),
  extra_test_indent extra_test_indent: Int,
) -> FormatIncrementalPartsResult {
  let #(headers, test_line) =
    format_one_result_parts_with_test_indent(
      False,
      result,
      previous_path,
      extra_test_indent,
    )
  let new_path = result.groups
  FormatIncrementalPartsResult(
    headers: headers,
    test_line: test_line,
    new_path: new_path,
  )
}

/// Format only the trailing summary line (no per-test output).
///
/// This gives the same line as `summary.format` from
/// `dream_test/reporters/summary`.
///
/// ## Parameters
///
/// - `report`: The run report to summarize
///
/// ## Returns
///
/// A single summary line as a `String` (including a trailing newline).
///
/// ## Example
///
/// ### Format only the summary line <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/reporters/bdd/format_summary_only.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/reporters/bdd.{format_summary_only}
/// import dream_test/types.{
///   type AssertionResult, type TestResult, Passed, TestResult, Unit, run_report,
/// }
///
/// pub fn passing_result() -> TestResult {
///   TestResult(
///     name: "passes",
///     groups: ["Example Suite"],
///     status: Passed,
///     duration_ms: 0,
///     tags: [],
///     failures: [],
///     kind: Unit,
///   )
/// }
///
/// pub fn summary_counts_the_passing_test() -> Result(AssertionResult, String) {
///   let summary =
///     format_summary_only(
///       run_report(
///         tests: [passing_result()],
///         hook_failures: [],
///         reporter_crashes: [],
///       ),
///     )
///
///   summary
///   |> should
///   |> match_equal("Summary: 1 run, 0 failed, 1 passed in 0ms\n")
///   |> require_match("expected the summary line")
/// }
/// ```
pub fn format_summary_only(report report: RunReport) -> String {
  summary.format(report)
}

fn format_bdd_sections(
  color: Bool,
  mode: BddOutputMode,
  report: RunReport,
) -> String {
  let summary = format_summary(color, report)
  let results = get_tests(report)
  let teardown_text = format_teardown_section(color, report)

  format_mode(mode, color, results, summary, teardown_text)
}

/// The summary line, after the teardown section when it has text.
fn get_summary_with_teardown(teardown_text: String, summary: String) -> String {
  case teardown_text {
    "" -> summary
    _ -> teardown_text <> "\n" <> summary
  }
}

fn find_failures(
  results: List(TestResult),
  reversed: List(TestResult),
) -> List(TestResult) {
  case results {
    [] -> reverse(reversed)
    [result, ..rest] -> {
      add_failure_if_needed(result, rest, reversed)
    }
  }
}

fn format_summary(color: Bool, report: RunReport) -> String {
  case color {
    True -> summary.format_in_color(report)
    False -> summary.format(report)
  }
}

/// The teardown section with a blank line before it, or `""` when no
/// teardown hook failed.
fn format_teardown_section(color: Bool, report: RunReport) -> String {
  case get_hook_failures(report), color {
    [], _ -> ""
    _, True -> "\n" <> format_in_color(get_hook_failures(report))
    _, False -> "\n" <> hook_failures.format(get_hook_failures(report))
  }
}

fn format_failures_header(color: Bool) -> String {
  apply_if(color, bold, apply_if(color, red, "Failures:"))
}

fn split_by_kind(
  results: List(TestResult),
) -> #(List(TestResult), List(TestResult)) {
  partition(results, is_gherkin_result)
}

fn format_unit_results(color: Bool, results: List(TestResult)) -> String {
  case results {
    [] -> ""
    _ -> {
      // Sort results by full_name to group tests from the same describe block together.
      // This ensures consistent output regardless of parallel execution order.
      let sorted = sort(results, compare_by_full_name)
      format_all_results(color, sorted, [], "")
    }
  }
}

fn compare_by_full_name(a: TestResult, b: TestResult) -> Order {
  compare_string_lists(
    get_full_name(a.groups, a.name),
    get_full_name(b.groups, b.name),
  )
}

fn compare_string_lists(a: List(String), b: List(String)) -> Order {
  case a, b {
    [], [] -> Eq
    [], _ -> Lt
    _, [] -> Gt
    [head_a, ..rest_a], [head_b, ..rest_b] ->
      compare_heads(head_a, head_b, rest_a, rest_b)
  }
}

fn format_all_results(
  color: Bool,
  results: List(TestResult),
  previous_path: List(String),
  accumulated: String,
) -> String {
  case results {
    [] -> accumulated
    [result, ..rest] -> {
      let formatted = format_one_result(color, result, previous_path)
      let updated = concat([accumulated, formatted])
      let new_path = result.groups
      format_all_results(color, rest, new_path, updated)
    }
  }
}

fn format_one_result_with_test_indent(
  color: Bool,
  result: TestResult,
  previous_path: List(String),
  extra_test_indent: Int,
) -> String {
  let #(headers, test_line) =
    format_one_result_parts_with_test_indent(
      color,
      result,
      previous_path,
      extra_test_indent,
    )
  concat([headers, test_line])
}

fn format_one_result(
  color: Bool,
  result: TestResult,
  previous_path: List(String),
) -> String {
  format_one_result_with_test_indent(color, result, previous_path, 0)
}

fn format_one_result_parts_with_test_indent(
  color: Bool,
  result: TestResult,
  previous_path: List(String),
  extra_test_indent: Int,
) -> #(String, String) {
  let current_path = result.groups
  let common_depth = count_common_prefix(previous_path, current_path, 0)
  let new_segments = drop(current_path, common_depth)
  let is_gherkin = is_gherkin_result(result)
  let headers =
    format_header_segments_for_kind(
      color,
      new_segments,
      common_depth,
      get_feature_depth(result),
      "",
    )
  let test_line =
    format_test_line_with_indent_for_kind(
      color,
      result,
      extra_test_indent,
      is_gherkin,
    )
  #(headers, test_line)
}

fn format_header_segments_for_kind(
  color: Bool,
  segments: List(String),
  depth: Int,
  feature_depth: Option(Int),
  accumulated: String,
) -> String {
  case segments {
    [] -> accumulated
    [segment, ..rest] -> {
      let indent = build_indent(depth)
      let label = format_group_label(feature_depth, depth, segment)
      let styled = apply_if(color, bold, apply_if(color, cyan, label))
      let header = concat([indent, styled, "\n"])
      let updated = concat([accumulated, header])
      format_header_segments_for_kind(
        color,
        rest,
        depth + 1,
        feature_depth,
        updated,
      )
    }
  }
}

fn count_common_prefix(
  previous: List(String),
  current: List(String),
  depth: Int,
) -> Int {
  case previous, current {
    [prev_head, ..prev_rest], [curr_head, ..curr_rest] ->
      count_common_prefix_check(
        prev_head,
        curr_head,
        prev_rest,
        curr_rest,
        depth,
      )
    _, _ -> depth
  }
}

fn count_common_prefix_check(
  prev_head: String,
  curr_head: String,
  prev_rest: List(String),
  curr_rest: List(String),
  depth: Int,
) -> Int {
  case prev_head == curr_head {
    True -> count_common_prefix(prev_rest, curr_rest, depth + 1)
    False -> depth
  }
}

fn format_test_line_with_indent_for_kind(
  color: Bool,
  result: TestResult,
  extra_indent: Int,
  is_gherkin: Bool,
) -> String {
  let depth = length(result.groups)
  let indent = build_indent(depth + extra_indent)
  let marker = format_status_marker(color, result.status)
  let name = case is_gherkin {
    True -> "Scenario: " <> result.name
    False -> result.name
  }
  let duration = format_duration(result.duration_ms)
  let colored_name = format_colored_name(result, color, name)
  let test_line = concat([indent, marker, " ", colored_name, duration, "\n"])
  let failure_text = format_failure_details(color, result, depth + extra_indent)
  concat([test_line, failure_text])
}

fn format_duration(duration_ms: Int) -> String {
  case duration_ms {
    // Don't show timing for very fast tests (< 1ms)
    ms if ms <= 0 -> ""
    ms -> " (" <> format_duration_ms(ms) <> ")"
  }
}

fn build_indent(level: Int) -> String {
  build_indent_recursive(level, "")
}

fn build_indent_recursive(level: Int, accumulated: String) -> String {
  case level {
    0 -> accumulated
    n -> build_indent_recursive(n - 1, concat([accumulated, "  "]))
  }
}

fn format_status_marker(color: Bool, status: Status) -> String {
  case status {
    Passed -> apply_if(color, green, "✓")
    Failed -> apply_if(color, red, "✗")
    Skipped -> apply_if(color, yellow, "-")
    Pending -> apply_if(color, yellow, "~")
    TimedOut -> apply_if(color, red, "!")
    SetupFailed -> apply_if(color, red, "⚠")
  }
}

fn format_failure_details(
  color: Bool,
  result: TestResult,
  indent_level: Int,
) -> String {
  case is_failure(result.status) {
    True ->
      format_all_failures(color, result.failures, indent_level, "")
      <> format_run_alone(color, result, indent_level)
    False -> ""
  }
}

/// The `Run it alone:` line of a failed test: the command that runs only
/// this test.
fn format_run_alone(
  color: Bool,
  result: TestResult,
  indent_level: Int,
) -> String {
  concat([
    build_indent(indent_level),
    "  ",
    apply_if(color, dim, "Run it alone: "),
    format_command(get_full_name(result.groups, result.name)),
    "\n",
  ])
}

fn format_all_failures(
  color: Bool,
  failures: List(AssertionFailure),
  indent_level: Int,
  accumulated: String,
) -> String {
  case failures {
    [] -> accumulated
    [failure, ..rest] -> {
      let formatted = format_one_failure(color, failure, indent_level)
      let updated = concat([accumulated, formatted])
      format_all_failures(color, rest, indent_level, updated)
    }
  }
}

fn format_one_failure(
  color: Bool,
  failure: AssertionFailure,
  indent_level: Int,
) -> String {
  let base_indent = build_indent(indent_level)

  let operator_text =
    apply_if(color, bold, apply_if(color, magenta, failure.operator))
  let header = concat([base_indent, "  ", operator_text, "\n"])
  let step_text = format_step_line(color, failure.payload, base_indent)
  let message_text = format_failure_message(color, failure.message, base_indent)
  let payload_text =
    format_failure_payload(
      color,
      build_step_cause(failure.payload),
      base_indent,
    )

  concat([header, step_text, message_text, payload_text])
}

/// The `Step:` line of a failure in a Gherkin step, or `""`.
fn format_step_line(
  color: Bool,
  payload: Option(FailurePayload),
  base_indent: String,
) -> String {
  case payload {
    Some(StepFailure(keyword:, text:, file:, line:, ..)) ->
      format_labelled_line(
        color,
        base_indent,
        "    Step: ",
        cyan,
        keyword <> " " <> text <> get_step_place(file, line),
      )
    _ -> ""
  }
}

/// The place of a step after its text: ` (file:line)`, ` (file)`,
/// ` (line N)`, or `""` when neither is known.
fn get_step_place(file: Option(String), line: Option(Int)) -> String {
  case file, line {
    Some(file), Some(line) -> " (" <> file <> ":" <> to_string(line) <> ")"
    Some(file), None -> " (" <> file <> ")"
    None, Some(line) -> " (line " <> to_string(line) <> ")"
    None, None -> ""
  }
}

/// The payload to show under the message: the payload inside a step
/// failure, or the payload itself.
fn build_step_cause(payload: Option(FailurePayload)) -> Option(FailurePayload) {
  case payload {
    Some(StepFailure(cause:, ..)) -> cause
    _ -> payload
  }
}

fn format_failure_message(
  color: Bool,
  message: String,
  base_indent: String,
) -> String {
  case message {
    "" -> ""
    _ -> format_labelled_line(color, base_indent, "    Message: ", red, message)
  }
}

/// One labelled value of a failure: `base_indent`, the label in dim, and
/// the value in `style`. Each line of the value after the first starts at
/// the column of the value, under its first line.
fn format_labelled_line(
  color: Bool,
  base_indent: String,
  label: String,
  style: fn(String) -> String,
  value: String,
) -> String {
  let margin = base_indent <> get_margin_after(label)
  concat([
    base_indent,
    apply_if(color, dim, label),
    apply_if(color, style, format_continuation(value, margin)),
    "\n",
  ])
}

fn format_failure_payload(
  color: Bool,
  payload: option.Option(FailurePayload),
  base_indent: String,
) -> String {
  case payload {
    Some(BooleanFailure(actual, expected)) ->
      format_boolean_failure(color, base_indent, actual, expected)
    Some(EqualityFailure(actual, expected)) ->
      format_expected_actual(color, base_indent, expected, actual)
    Some(OptionFailure(actual, expected_some)) ->
      format_option_failure(color, base_indent, actual, expected_some)
    Some(ResultFailure(actual, expected_ok)) ->
      format_result_failure(color, base_indent, actual, expected_ok)
    Some(CollectionFailure(actual, expected, operation)) ->
      format_collection_failure(color, base_indent, actual, expected, operation)
    Some(ComparisonFailure(actual, expected, operator)) ->
      format_comparison_failure(color, base_indent, actual, expected, operator)
    Some(StringMatchFailure(actual, pattern, operation)) ->
      format_string_failure(color, base_indent, actual, pattern, operation)
    Some(SnapshotFailure(actual, expected, snapshot_path, is_missing)) ->
      format_snapshot_failure(
        color,
        actual,
        expected,
        snapshot_path,
        is_missing,
        base_indent,
      )
    Some(CustomMatcherFailure(actual, description)) ->
      format_custom_failure(color, base_indent, actual, description)
    _ -> ""
  }
}

fn format_expected_actual(
  color: Bool,
  base_indent: String,
  expected: String,
  actual: String,
) -> String {
  case is_diff_useful(expected: expected, actual: actual) {
    True ->
      diff.format(
        expected: expected,
        actual: actual,
        indent: base_indent <> "    ",
        color: color,
      )
    False -> format_expected_actual_lines(color, base_indent, expected, actual)
  }
}

fn format_expected_actual_lines(
  color: Bool,
  base_indent: String,
  expected: String,
  actual: String,
) -> String {
  let expected_label = apply_if(color, dim, "    Expected: ")
  let actual_label = apply_if(color, dim, "    Actual:   ")
  concat([
    base_indent,
    expected_label,
    apply_if(color, green, expected),
    "\n",
    base_indent,
    actual_label,
    apply_if(color, red, actual),
    "\n",
  ])
}

fn format_snapshot_failure(
  color: Bool,
  actual: String,
  expected: String,
  snapshot_path: String,
  is_missing: Bool,
  base_indent: String,
) -> String {
  case is_missing {
    True ->
      concat([
        base_indent,
        apply_if(color, dim, "    Snapshot missing: "),
        apply_if(color, yellow, snapshot_path),
        "\n",
      ])
    False ->
      concat([
        base_indent,
        apply_if(color, dim, "    Snapshot: "),
        apply_if(color, cyan, snapshot_path),
        "\n",
        format_expected_actual(color, base_indent, expected, actual),
      ])
  }
}

/// The depth of the Feature group of a result: the group before its Rule
/// group, or its last group outside a Rule. `None` when the result is in
/// no Feature group: a unit test, or a scenario with `feature: None`.
fn get_feature_depth(result: TestResult) -> Option(Int) {
  case result.kind {
    GherkinScenario(feature: Some(_), rule: Some(_), ..) ->
      Some(length(result.groups) - 2)
    GherkinScenario(feature: Some(_), rule: None, ..) ->
      Some(length(result.groups) - 1)
    _ -> None
  }
}

fn format_mode(
  mode: BddOutputMode,
  color: Bool,
  results: List(TestResult),
  summary: String,
  teardown_text: String,
) -> String {
  case mode {
    BddSummaryOnly -> get_summary_with_teardown(teardown_text, summary)
    BddFailuresOnly ->
      format_failed_tests(color, results, teardown_text, summary)
    BddFull -> format_full_report(color, results, teardown_text, summary)
  }
}

fn format_failed_tests(
  color: Bool,
  results: List(TestResult),
  teardown_text: String,
  summary: String,
) -> String {
  let failures = find_failures(results, [])
  let failures_text = format_all_results(color, failures, [], "")
  concat([failures_text, teardown_text, "\n", summary])
}

fn format_full_report(
  color: Bool,
  results: List(TestResult),
  teardown_text: String,
  summary: String,
) -> String {
  let results_text = format_all_results(color, results, [], "")
  let failures = find_failures(results, [])
  let failures_text = case failures {
    [] -> ""
    _ ->
      "\n"
      <> format_failures_header(color)
      <> "\n"
      <> format_all_results(color, failures, [], "")
  }
  concat([results_text, failures_text, teardown_text, "\n", summary])
}

fn add_failure_if_needed(
  result: TestResult,
  rest: List(TestResult),
  reversed: List(TestResult),
) -> List(TestResult) {
  case is_failure(result.status) {
    True -> find_failures(rest, [result, ..reversed])
    False -> find_failures(rest, reversed)
  }
}

fn compare_heads(
  head_a: String,
  head_b: String,
  rest_a: List(String),
  rest_b: List(String),
) -> Order {
  case compare(head_a, head_b) {
    Eq -> compare_string_lists(rest_a, rest_b)
    other -> other
  }
}

fn format_group_label(
  feature_depth: Option(Int),
  depth: Int,
  segment: String,
) -> String {
  case feature_depth == Some(depth) {
    True -> "Feature: " <> segment
    False -> segment
  }
}

fn format_colored_name(
  result: TestResult,
  color: Bool,
  name: String,
) -> String {
  case result.status {
    Passed -> name
    Failed -> apply_if(color, red, name)
    SetupFailed -> apply_if(color, red, name)
    TimedOut -> apply_if(color, red, name)
    Skipped -> apply_if(color, yellow, name)
    Pending -> apply_if(color, yellow, name)
  }
}

fn format_boolean_failure(
  color: Bool,
  base_indent: String,
  actual: Bool,
  expected: Bool,
) -> String {
  let expected_text = format_boolean(expected)
  let actual_text = format_boolean(actual)
  format_expected_actual(color, base_indent, expected_text, actual_text)
}

fn format_option_failure(
  color: Bool,
  base_indent: String,
  actual: String,
  expected_some: Bool,
) -> String {
  let expected_text = case expected_some {
    True -> "Some(_)"
    False -> "None"
  }
  format_expected_actual(color, base_indent, expected_text, actual)
}

fn format_result_failure(
  color: Bool,
  base_indent: String,
  actual: String,
  expected_ok: Bool,
) -> String {
  let expected_text = case expected_ok {
    True -> "Ok(_)"
    False -> "Error(_)"
  }
  format_expected_actual(color, base_indent, expected_text, actual)
}

fn format_collection_failure(
  color: Bool,
  base_indent: String,
  actual: String,
  expected: String,
  operation: String,
) -> String {
  let op_line =
    base_indent
    <> apply_if(color, dim, "    Operation: ")
    <> apply_if(color, cyan, operation)
    <> "\n"
  op_line <> format_expected_actual(color, base_indent, expected, actual)
}

fn format_comparison_failure(
  color: Bool,
  base_indent: String,
  actual: String,
  expected: String,
  operator: String,
) -> String {
  let op_line =
    base_indent
    <> apply_if(color, dim, "    Operator: ")
    <> apply_if(color, cyan, operator)
    <> "\n"
  op_line <> format_expected_actual(color, base_indent, expected, actual)
}

fn format_string_failure(
  color: Bool,
  base_indent: String,
  actual: String,
  pattern: String,
  operation: String,
) -> String {
  let op_line =
    base_indent
    <> apply_if(color, dim, "    Operation: ")
    <> apply_if(color, cyan, operation)
    <> "\n"
  let pat_line =
    format_labelled_line(color, base_indent, "    Pattern:   ", green, pattern)
  let actual_line =
    format_labelled_line(color, base_indent, "    Actual:    ", red, actual)
  op_line <> pat_line <> actual_line
}

fn format_custom_failure(
  color: Bool,
  base_indent: String,
  actual: String,
  description: String,
) -> String {
  let desc_line =
    format_labelled_line(
      color,
      base_indent,
      "    Description: ",
      cyan,
      description,
    )
  let actual_line =
    format_labelled_line(color, base_indent, "    Actual:      ", red, actual)
  desc_line <> actual_line
}

fn format_boolean(value: Bool) -> String {
  case value {
    True -> "True"
    False -> "False"
  }
}
