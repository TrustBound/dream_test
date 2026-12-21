import dream_errors.{Timeout}
import dream_test/errors.{vm_error_to_error}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import dream_test/vm.{TimedOut, format_error}

pub fn tests() {
  describe("VmError", [
    it("preserves TimedOut as the cause", fn() {
      // Arrange
      let cause = TimedOut(5, "out", "err")
      // Act
      let mapped = vm_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Timeout(format_error(cause), cause))
      |> require_match("expected Timeout with the original TimedOut cause")
    }),
  ])
}
