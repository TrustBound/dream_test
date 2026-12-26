import dream_test/clock.{Request, add_time, get_clock, start_frozen, start_timer}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/erlang/process.{new_subject, receive}
import gleam/option.{None}

pub fn tests() {
  describe("clock.start_timer", [
    it("Send a delayed message", fn() {
      // Arrange
      let frozen = start_frozen(0, None)
      let inbox = new_subject()
      let request = Request(inbox, 25, "done")
      let assert Ok(_) = start_timer(get_clock(frozen), request)
      let assert Ok(_) = add_time(frozen, 25)
      // Act
      let observed = receive(inbox, 0)
      // Assert
      observed
      |> should
      |> match_equal(Ok("done"))
      |> require_match("Send a delayed message")
    }),
  ])
}
