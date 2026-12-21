import dream_errors.{Invalid}
import dream_test/errors.{selection_error_to_error}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/selection.{MissingArgument, format_selection_error}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("SelectionError", [
    it("preserves MissingArgument as the cause", fn() {
      // Arrange
      let cause = MissingArgument
      // Act
      let mapped = selection_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Invalid(format_selection_error(cause), cause))
      |> require_match(
        "expected Invalid with the original MissingArgument cause",
      )
    }),
  ])
}
