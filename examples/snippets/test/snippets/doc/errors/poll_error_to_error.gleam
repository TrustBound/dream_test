import dream_errors.{Timeout}
import dream_test/errors.{poll_error_to_error}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/process.{DeadlineReached}
import dream_test/unit.{describe, it}
import gleam/option.{Some}

pub fn tests() {
  describe("PollError(reason)", [
    it("preserves DeadlineReached as the cause", fn() {
      // Arrange
      let cause = DeadlineReached(Some("busy"))
      // Act
      let mapped = poll_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Timeout("Polling deadline reached", cause))
      |> require_match(
        "expected Timeout with the original DeadlineReached cause",
      )
    }),
  ])
}
