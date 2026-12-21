import dream_errors.{Invalid}
import dream_test/errors.{parse_error_to_error}
import dream_test/gherkin/parser.{
  MissingFeature, ParseError, parse_error_to_string,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("ParseError", [
    it("preserves ParseError as the cause", fn() {
      // Arrange
      let cause = ParseError(1, MissingFeature)
      // Act
      let mapped = parse_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Invalid(parse_error_to_string(cause), cause))
      |> require_match("expected Invalid with the original ParseError cause")
    }),
  ])
}
