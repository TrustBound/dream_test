import dream_test/gherkin/types.{
  KeywordScenarioOutline, scenario_keyword_to_string,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult} as _

pub fn scenario_outline_reads_as_scenario_outline() -> Result(
  AssertionResult,
  String,
) {
  scenario_keyword_to_string(KeywordScenarioOutline)
  |> should
  |> match_equal("Scenario Outline")
  |> require_match("expected Scenario Outline")
}
