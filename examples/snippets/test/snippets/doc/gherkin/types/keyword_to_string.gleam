import dream_test/gherkin/types.{Given, keyword_to_string}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult} as _

pub fn given_reads_as_given() -> Result(AssertionResult, String) {
  keyword_to_string(Given)
  |> should
  |> match_equal("Given")
  |> require_match("expected Given")
}
