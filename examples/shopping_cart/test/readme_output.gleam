//// Checks the report that the README of this example shows.
//// `scripts/examples.sh` in the repository root runs it with
//// `gleam run -m readme_output`.
////
//// The test runs the two features of the example with no output, sets the
//// duration of every test to 0, so that the report is the same in every
//// run, renders the report as `bdd.new()` prints it at the end of a run,
//// and compares it with `test/outputs/readme_report.txt`.

import dream_test/file.{read}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd.{render}
import dream_test/reporters/types.{BddFull, BddReporterConfig} as _
import dream_test/runner.{
  run, set_exit_on_failure, set_results_reporters, silent,
}
import dream_test/types.{
  type RunReport, type TestResult, TestResult, get_hook_failures,
  get_reporter_crashes, get_tests, run_report,
}
import dream_test/unit.{describe, it}
import features/shopping_cart as shopping_cart_feature
import features/shopping_cart_file as shopping_cart_file_feature
import gleam/list.{map}

/// The report that the README shows.
const readme_report_path = "test/outputs/readme_report.txt"

pub fn tests() {
  describe("README output", [
    it("the README shows the report of the two features", fn() {
      // Act
      let report =
        runner.new([
          shopping_cart_feature.tests(),
          shopping_cart_file_feature.tests(),
        ])
        |> silent()
        |> run()
        |> without_durations()
        |> render_as_bdd_new()

      // Assert
      Ok(report)
      |> should
      |> match_equal(read(readme_report_path))
      |> require_match("expected the report in " <> readme_report_path)
    }),
  ])
}

pub fn main() {
  runner.new([tests()])
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}

/// The report as `bdd.new()` prints it: with no colour, every test.
fn render_as_bdd_new(report: RunReport) -> String {
  render(config: BddReporterConfig(color: False, mode: BddFull), report: report)
}

/// The report with the duration of every test set to 0.
fn without_durations(report: RunReport) -> RunReport {
  run_report(
    tests: map(get_tests(report), without_duration),
    hook_failures: get_hook_failures(report),
    reporter_crashes: get_reporter_crashes(report),
  )
}

fn without_duration(result: TestResult) -> TestResult {
  TestResult(..result, duration_ms: 0)
}
