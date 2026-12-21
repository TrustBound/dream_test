import dream_test/gherkin/parser.{parse_file}
import dream_test/gherkin/steps.{build_feature_suite}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{run}
import dream_test/types.{type TestResult, get_full_name, get_tests}
import dream_test/unit.{describe, it}
import gleam/list.{map}
import gleam/string.{join}

pub fn tests() {
  describe("Gherkin Rules and Examples", [
    it("names each test after its Rule and its Examples section", fn() {
      // Arrange
      let assert Ok(feature) = parse_file("test/features/stock.feature")
      let suite =
        build_feature_suite(registry: steps.new(initial: Nil), feature: feature)

      // Act
      let actual_value =
        runner.new([suite])
        |> run()
        |> get_tests
        |> map(full_name)

      // Assert
      actual_value
      |> should
      |> match_equal([
        "Stock control > Rule: An item can be sold only when it is in stock > Sell from stock",
        "Stock control > Rule: An item can be sold only when it is in stock > Sell different amounts (Small orders, Example 1)",
        "Stock control > Rule: An item can be sold only when it is in stock > Sell different amounts (Small orders, Example 2)",
        "Stock control > Rule: An item can be sold only when it is in stock > Sell different amounts (Large orders, Example 3)",
        "Stock control > Rule: A sold-out shop sells nothing > Nothing to sell",
      ])
      |> require_match("expected the Rule group and the Examples name")
    }),
  ])
}

fn full_name(result: TestResult) -> String {
  join(get_full_name(result.groups, result.name), " > ")
}
