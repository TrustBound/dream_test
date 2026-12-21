import dream_test/gherkin/types.{KeywordExample, scenario_keyword_to_string}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult} as _

pub fn example_reads_as_example() -> Result(AssertionResult, String) {
  scenario_keyword_to_string(KeywordExample)
  |> should
  |> match_equal("Example")
  |> require_match("expected Example")
}
