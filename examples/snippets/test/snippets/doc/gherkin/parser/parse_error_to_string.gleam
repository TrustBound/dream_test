import dream_test/gherkin/parser.{
  MissingFeature, ParseError, parse_error_to_string,
}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/types.{type AssertionResult}

pub fn missing_feature_error_names_line_one() -> Result(AssertionResult, String) {
  parse_error_to_string(ParseError(line: 1, problem: MissingFeature))
  |> should
  |> be_equal("line 1: No Feature found in content")
  |> or_fail_with("expected the rendered parse error")
}
