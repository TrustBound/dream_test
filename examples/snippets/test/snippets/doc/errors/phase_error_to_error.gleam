import dream_errors.{Invalid}
import dream_test/errors.{phase_error_to_error}
import dream_test/gherkin/types.{And, MissingPhase, keyword_to_string}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("PhaseError", [
    it("preserves MissingPhase as the cause", fn() {
      // Arrange
      let cause = MissingPhase(And)
      // Act
      let mapped = phase_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Invalid(
        keyword_to_string(cause.keyword) <> " needs a previous step",
        cause,
      ))
      |> require_match("expected Invalid with the original MissingPhase cause")
    }),
  ])
}
