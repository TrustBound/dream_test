import dream_test/gherkin/parser.{
  ParseError, RepeatedDocString, parse_error_to_string,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn parse_error_names_its_line() -> Result(AssertionResult, String) {
  parse_error_to_string(ParseError(line: 3, problem: RepeatedDocString))
  |> should
  |> match_equal("line 3: Step cannot have more than one DocString")
  |> require_match("expected the rendered parse error")
}
