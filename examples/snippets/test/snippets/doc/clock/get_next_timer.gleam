import dream_test/clock.{
  type Clock, Request, add_time, get_clock, get_next_timer, start_test_clock,
  start_timer,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/erlang/process.{new_subject, receive_forever, spawn}

pub fn tests() {
  describe("Retry worker", [
    it("doubles the delay after the first retry", fn() {
      // Arrange
      let time = start_test_clock(at_ms: 0)
      let source = get_clock(time)
      let worker = spawn(fn() { run_worker(source) })
      let first = get_next_timer(time, worker)
      let assert Ok(_) = add_time(time, first.delay_ms)

      // Act
      let retry = get_next_timer(time, worker)

      // Assert
      retry.delay_ms
      |> should
      |> match_equal(2000)
      |> require_match("expected a two-second delay after the first retry")
    }),
  ])
}

fn run_worker(source: Clock) {
  let inbox = new_subject()
  let assert Ok(_) = start_timer(source, Request(inbox, 1000, Nil))
  receive_forever(inbox)
  let assert Ok(_) = start_timer(source, Request(inbox, 2000, Nil))
  Nil
}
