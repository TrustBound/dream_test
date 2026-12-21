import dream_errors.{NotFound}
import dream_test/errors.{file_error_to_error}
import dream_test/file.{error_to_string}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("FileError", [
    it("preserves file.NotFound as the cause", fn() {
      // Arrange
      let cause = file.NotFound("fixture")
      // Act
      let mapped = file_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(NotFound(error_to_string(cause), cause))
      |> require_match(
        "expected NotFound with the original file.NotFound cause",
      )
    }),
  ])
}
