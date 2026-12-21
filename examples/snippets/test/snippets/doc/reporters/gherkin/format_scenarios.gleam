import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/gherkin.{format_scenarios}
import dream_test/suite.{type TestSuite}
import dream_test/types.{GherkinScenario, Passed, TestResult}
import dream_test/unit.{describe, it}
import gleam/option.{None, Some}

pub fn tests() -> TestSuite {
  describe("Gherkin scenario lines", [
    it("format_scenarios gives the lines without a summary", fn() {
      // Arrange
      let result =
        TestResult(
          name: "Adding items",
          groups: ["Shopping Cart"],
          status: Passed,
          duration_ms: 0,
          tags: [],
          failures: [],
          kind: GherkinScenario(
            scenario_id: "cart",
            feature: Some("Shopping Cart"),
            rule: None,
          ),
        )

      // Act
      let actual_value = format_scenarios([result])

      // Assert
      actual_value
      |> should
      |> match_equal("Feature: Shopping Cart\n  Scenario: Adding items ✓\n")
      |> require_match("expected one feature line and one scenario line")
    }),
  ])
}
