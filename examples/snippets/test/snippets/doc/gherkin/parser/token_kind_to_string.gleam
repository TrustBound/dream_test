import dream_test/gherkin/parser.{EndOfFile, token_kind_to_string}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn end_of_file_has_a_description() -> Result(AssertionResult, String) {
  token_kind_to_string(EndOfFile)
  |> should
  |> match_equal("the end of the file")
  |> require_match("expected the end of file description")
}
