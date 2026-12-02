import dream_test/gherkin/types.{
  KeywordScenarioOutline, scenario_keyword_to_string,
}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/types.{type AssertionResult} as _

pub fn scenario_outline_reads_as_scenario_outline() -> Result(
  AssertionResult,
  String,
) {
  scenario_keyword_to_string(KeywordScenarioOutline)
  |> should
  |> be_equal("Scenario Outline")
  |> or_fail_with("expected Scenario Outline")
}
