import dream_test/clock.{
  type Clock, Request, add_time, get_clock, get_next_timer, get_time,
  start_test_clock, start_timer,
}
import dream_test/context.{value}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{new, run, set_exit_on_failure}
import dream_test/unit_context.{describe, it}
import gleam/erlang/process.{new_subject, receive_forever, send, spawn}
import gleam/list.{reverse}

type Response {
  Unavailable
  Accepted
}

pub fn main() {
  new([tests()]) |> set_exit_on_failure |> run
}

pub fn tests() {
  let context = value([Unavailable, Unavailable, Accepted])

  describe("Delivery worker", context, [
    it("retries after one second and then two seconds", fn(responses) {
      // Arrange
      let time = start_test_clock(at_ms: 0)
      let source = get_clock(time)
      let completed = new_subject()
      let worker =
        spawn(fn() { send(completed, run_worker(source, responses, 1000, [])) })

      let first = get_next_timer(time, worker)
      let assert Ok(_) = add_time(time, first.delay_ms)
      let second = get_next_timer(time, worker)
      let assert Ok(_) = add_time(time, second.delay_ms)

      // Act
      let attempt_times = receive_forever(completed)

      // Assert
      attempt_times
      |> should
      |> match_equal([0, 1000, 3000])
      |> require_match("expected attempts at 0 ms, 1000 ms and 3000 ms")
    }),
  ])
}

fn run_worker(
  source: Clock,
  responses: List(Response),
  delay_ms: Int,
  attempts: List(Int),
) -> List(Int) {
  let assert [response, ..remaining] = responses
  let recorded = [get_time(source), ..attempts]

  case response {
    Accepted -> reverse(recorded)
    Unavailable -> {
      let inbox = new_subject()
      let assert Ok(_) = start_timer(source, Request(inbox, delay_ms, Nil))
      receive_forever(inbox)
      run_worker(source, remaining, delay_ms * 2, recorded)
    }
  }
}
