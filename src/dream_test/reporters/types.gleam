//// Configuration types of the results reporters.
////
//// `runner.set_results_reporters(...)` takes a list of `ResultsReporter`
//// values. Each one formats the run report once, at the end of the run.
//// The live progress bar has its own event type,
//// `dream_test/reporters/progress.ProgressEvent`.

import dream_test/types.{type RunReport}

// ============================================================================
// Results reporter configuration (end-of-run)
// ============================================================================

/// Which parts of a BDD report to print at the end of the run.
pub type BddOutputMode {
  /// Print the full hierarchical results, then repeat failures, then summary.
  BddFull
  /// Print failures (repeated), the setup and teardown failures, and the
  /// summary.
  BddFailuresOnly
  /// Print the summary, after the setup and teardown failures when there
  /// are any.
  BddSummaryOnly
}

/// Configuration for the BDD results reporter.
pub type BddReporterConfig {
  /// Choose what the text reporter prints and how to style it.
  BddReporterConfig(color: Bool, mode: BddOutputMode)
}

/// Configuration for the JSON results reporter.
pub type JsonReporterConfig {
  /// Configure the machine-readable test report.
  JsonReporterConfig(pretty: Bool)
}

/// Results reporters format the end-of-run results into one output block each.
///
/// They are executed in the order provided to `runner.set_results_reporters(...)`.
/// The runner writes every report before it checks coverage, and before
/// `runner.set_exit_on_failure()` ends the program. Thus each report prints,
/// also when the run fails.
pub type ResultsReporter {
  /// The BDD report. Make it with `dream_test/reporters/bdd.new()`.
  Bdd(BddReporterConfig)
  /// The JSON report. Make it with `dream_test/reporters/json.new()`.
  Json(JsonReporterConfig)
  /// Your own report format. At the end of the run, the runner calls
  /// `render` one time with the run report, and writes the text that it
  /// returns. The runner adds no newline, so end the text with `"\n"`.
  /// The runner calls `render` in the process of the run, so `render` must
  /// return. An abnormal exit signal sent to the process of the run, for
  /// example from a linked process that `render` starts, is not caught and
  /// ends the run.
  ///
  /// If `render` crashes, the runner writes a `Results reporter failed`
  /// error to the error output, also in a silent run. The error names the
  /// position of the reporter in the list and the crash, on one line: the
  /// lines of the crash, each without the spaces at its start, joined with
  /// one space. When that line is longer than 200 characters, the error
  /// shows the first 200 characters and then ` ... (cut at 200 characters,
  /// and types.report_reporter_crashes has the full reason)`. The first reporter in the list is at position
  /// 1, and every reporter counts, `Bdd` and `Json` included. The runner
  /// then goes on with the next reporter and with coverage. The report that
  /// `runner.run` returns has the crash (see
  /// `types.report_reporter_crashes`), so `types.failed` is `True`. With
  /// `runner.exit_on_failure()`, the program ends with exit status 1 after
  /// all the output is written.
  ///
  /// ### Add a custom report <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/reporters/types/custom.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
  ///
  /// ```gleam
  /// import dream_test/matchers.{succeed}
  /// import dream_test/reporters/types.{Custom} as _
  /// import dream_test/runner.{new, run, set_exit_on_failure, set_results_reporters}
  /// import dream_test/suite.{type TestSuite}
  /// import dream_test/types.{type RunReport, failed}
  /// import dream_test/unit.{describe, it}
  ///
  /// pub fn tests() -> TestSuite {
  ///   describe("Example", [
  ///     it("works", fn() {
  ///       // Act
  ///       let outcome = succeed()
  ///
  ///       // Assert
  ///       Ok(outcome)
  ///     }),
  ///   ])
  /// }
  ///
  /// pub fn my_report(report: RunReport) -> String {
  ///   case failed(report) {
  ///     True -> "My report: failed\n"
  ///     False -> "My report: passed\n"
  ///   }
  /// }
  ///
  /// pub fn main() -> RunReport {
  ///   new([tests()])
  ///   |> set_results_reporters([Custom(my_report)])
  ///   |> set_exit_on_failure()
  ///   |> run()
  /// }
  /// ```
  Custom(render: fn(RunReport) -> String)
}
