import dream_test/gherkin/parser.{
  MissingFeature, ParseError, parse_error_to_string,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn missing_feature_error_names_line_one() -> Result(AssertionResult, String) {
  parse_error_to_string(ParseError(line: 1, problem: MissingFeature))
  |> should
  |> match_equal("line 1: No Feature found in content")
  |> require_match("expected the rendered parse error")
}
