import dream_test/matchers.{be_equal, be_true, or_fail_with, should}
import dream_test/runner.{new, run, silent}
import dream_test/types.{
  type RunReport, type TestResult, failed, is_failure, report_tests,
}
import dream_test/unit.{describe, it}
import gleam/list.{filter, map}
import snippets/guides/getting_started_failing_test.{failing_tests}

pub fn tests() {
  describe("The calculator tests", [
    it("fail the run when a test fails", fn() {
      // Act
      let report =
        new([failing_tests()])
        |> silent()
        |> run()

      // Assert
      failed(report)
      |> should
      |> be_true()
      |> or_fail_with("a failing test should fail the run")
    }),
    it("report the failing test by its name", fn() {
      // Act
      let report =
        new([failing_tests()])
        |> silent()
        |> run()

      // Assert
      failed_test_names(report)
      |> should
      |> be_equal(["rounds a division up"])
      |> or_fail_with("only the rounding test should fail")
    }),
  ])
}

fn failed_test_names(report: RunReport) -> List(String) {
  report_tests(report)
  |> filter(is_failed)
  |> map(test_name)
}

fn is_failed(result: TestResult) -> Bool {
  is_failure(result.status)
}

fn test_name(result: TestResult) -> String {
  result.name
}
