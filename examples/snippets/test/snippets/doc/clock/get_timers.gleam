import dream_test/clock.{
  Registration, Request, add_time, get_clock, get_timers, start_frozen,
  start_timer,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/erlang/process.{new_subject, self}
import gleam/option.{None}

pub fn tests() {
  describe("clock.get_timers", [
    it("Inspect the original delay", fn() {
      // Arrange
      let frozen = start_frozen(20, None)
      let request = Request(new_subject(), 5, Nil)
      let assert Ok(timer) = start_timer(get_clock(frozen), request)
      let assert Ok(_) = add_time(frozen, 3)
      // Act
      let observed = get_timers(frozen)
      // Assert
      observed
      |> should
      |> match_equal([Registration(timer, self(), 5, 25)])
      |> require_match("Inspect the original delay")
    }),
  ])
}
