import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{new, run, set_test_filter, silent}
import dream_test/types.{type RunReport, type TestResult, get_tests}
import dream_test/unit.{describe, it}
import gleam/list.{map}
import snippets/guides/writing_tests_cart
import snippets/guides/writing_tests_filter.{only_smoke, without_integration}

pub fn tests() {
  describe("The cart filters", [
    it("keep only the smoke test", fn() {
      // Act
      let report =
        new([writing_tests_cart.tests()])
        |> set_test_filter(only_smoke)
        |> silent()
        |> run()

      // Assert
      test_names(report)
      |> should
      |> match_equal(["is 0 for an empty cart"])
      |> require_match("only the smoke test should run")
    }),
    it("leave out the integration group", fn() {
      // Act
      let report =
        new([writing_tests_cart.tests()])
        |> set_test_filter(without_integration)
        |> silent()
        |> run()

      // Assert
      test_names(report)
      |> should
      |> match_equal([
        "is 0 for an empty cart", "adds the prices",
        "takes 10% off above 100.00", "never goes below 0",
      ])
      |> require_match("every test but the checkout test should run")
    }),
  ])
}

fn test_names(report: RunReport) -> List(String) {
  get_tests(report)
  |> map(test_name)
}

fn test_name(result: TestResult) -> String {
  result.name
}
