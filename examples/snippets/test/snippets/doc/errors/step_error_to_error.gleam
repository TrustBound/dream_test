import dream_errors.{Invalid}
import dream_test/errors.{step_error_to_error}
import dream_test/gherkin/steps.{MissingCapture, format_step_error}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("StepError", [
    it("preserves MissingCapture as the cause", fn() {
      // Arrange
      let cause = MissingCapture(2, 1)
      // Act
      let mapped = step_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Invalid(format_step_error(cause), cause))
      |> require_match(
        "expected Invalid with the original MissingCapture cause",
      )
    }),
  ])
}
