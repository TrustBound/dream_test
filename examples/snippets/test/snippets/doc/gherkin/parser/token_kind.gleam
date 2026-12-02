import dream_test/gherkin/parser.{ScenarioLine, token_kind_to_string}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/types.{type AssertionResult}

pub fn scenario_line_has_a_description() -> Result(AssertionResult, String) {
  token_kind_to_string(ScenarioLine)
  |> should
  |> be_equal("a Scenario line")
  |> or_fail_with("expected the Scenario line description")
}
