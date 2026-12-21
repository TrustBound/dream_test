import dream_errors.{Failed}
import dream_test/errors.{sandbox_error_to_error}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/sandbox.{SetupExited, format_sandbox_error}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("SandboxError", [
    it("preserves SetupExited as the cause", fn() {
      // Arrange
      let cause = SetupExited("shutdown")
      // Act
      let mapped = sandbox_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Failed(format_sandbox_error(cause), cause))
      |> require_match("expected Failed with the original SetupExited cause")
    }),
  ])
}
