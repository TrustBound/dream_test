import dream_test/clock.{Request, add_time, get_clock, start_frozen, start_timer}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/erlang/process.{new_subject, receive, receive_forever, spawn}
import gleam/option.{Some}

pub fn tests() {
  describe("clock.get_clock", [
    it("Inject time into a worker", fn() {
      // Arrange
      let events = new_subject()
      let frozen = start_frozen(0, Some(events))
      let source = get_clock(frozen)
      let inbox = new_subject()
      let worker =
        spawn(fn() { start_timer(source, Request(inbox, 5, "ready")) })
      let registration = receive_forever(events)
      let assert True = registration.caller == worker
      let assert Ok(_) = add_time(frozen, 5)
      // Act
      let observed = receive(inbox, 0)
      // Assert
      observed
      |> should
      |> match_equal(Ok("ready"))
      |> require_match("Inject time into a worker")
    }),
  ])
}
