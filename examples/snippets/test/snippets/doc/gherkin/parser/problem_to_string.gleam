import dream_test/gherkin/parser.{RepeatedDocString, problem_to_string}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn repeated_doc_string_has_a_message() -> Result(AssertionResult, String) {
  problem_to_string(RepeatedDocString)
  |> should
  |> match_equal("Step cannot have more than one DocString")
  |> require_match("expected the repeated DocString message")
}
