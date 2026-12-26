import dream_test/clock.{
  Request, get_clock, start_frozen, start_timer, stop_timer,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/erlang/process.{new_subject}
import gleam/option.{None}

pub fn tests() {
  describe("clock.stop_timer", [
    it("Cancel before expiry", fn() {
      // Arrange
      let frozen = start_frozen(0, None)
      let request = Request(new_subject(), 5, Nil)
      let assert Ok(timer) = start_timer(get_clock(frozen), request)
      // Act
      let observed = stop_timer(timer)
      // Assert
      observed
      |> should
      |> match_equal(True)
      |> require_match("Cancel before expiry")
    }),
  ])
}
