import dream_test/matchers.{match_equal, match_true, require_match, should}
import dream_test/runner.{new, run, silent}
import dream_test/types.{
  type RunReport, type TestResult, failed, get_tests, is_failure,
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
      |> match_true()
      |> require_match("a failing test should fail the run")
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
      |> match_equal(["rounds a division up"])
      |> require_match("only the rounding test should fail")
    }),
  ])
}

fn failed_test_names(report: RunReport) -> List(String) {
  get_tests(report)
  |> filter(is_failed)
  |> map(test_name)
}

fn is_failed(result: TestResult) -> Bool {
  is_failure(result.status)
}

fn test_name(result: TestResult) -> String {
  result.name
}
