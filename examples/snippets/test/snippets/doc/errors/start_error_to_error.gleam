import dream_errors.{Timeout}
import dream_test/errors.{start_error_to_error}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/process.{format_start_error}
import dream_test/unit.{describe, it}
import gleam/otp/actor.{InitTimeout}

pub fn tests() {
  describe("StartError", [
    it("preserves InitTimeout as the cause", fn() {
      // Arrange
      let cause = InitTimeout
      // Act
      let mapped = start_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Timeout(format_start_error(cause), cause))
      |> require_match("expected Timeout with the original InitTimeout cause")
    }),
  ])
}
