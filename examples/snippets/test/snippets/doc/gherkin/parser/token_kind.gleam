import dream_test/gherkin/parser.{ScenarioLine, token_kind_to_string}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn scenario_line_has_a_description() -> Result(AssertionResult, String) {
  token_kind_to_string(ScenarioLine)
  |> should
  |> match_equal("a Scenario line")
  |> require_match("expected the Scenario line description")
}
