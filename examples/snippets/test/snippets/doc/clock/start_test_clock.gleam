import dream_test/clock.{get_clock, get_time, start_test_clock}
import dream_test/context.{value}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit_context.{describe, it}

pub fn tests() {
  describe("Invoice reminders", value(1200), [
    it("starts at the invoice issue time", fn(issued_at) {
      // Arrange
      let time = start_test_clock(at_ms: issued_at)

      // Act
      let reading = get_time(get_clock(time))

      // Assert
      reading
      |> should
      |> match_equal(1200)
      |> require_match("expected the issue time from the existing context")
    }),
  ])
}
