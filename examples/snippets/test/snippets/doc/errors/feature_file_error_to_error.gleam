import dream_errors.{NotFound}
import dream_test/errors.{feature_file_error_to_error}
import dream_test/gherkin/parser.{
  NoMatchingFeatureFiles, feature_file_error_to_string,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("FeatureFileError", [
    it("preserves NoMatchingFeatureFiles as the cause", fn() {
      // Arrange
      let cause = NoMatchingFeatureFiles("*.feature")
      // Act
      let mapped = feature_file_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(NotFound(feature_file_error_to_string(cause), cause))
      |> require_match(
        "expected NotFound with the original NoMatchingFeatureFiles cause",
      )
    }),
  ])
}
