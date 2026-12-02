import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/process.{Increment, SetCount, get_count, start_counter}
import dream_test/types.{type AssertionResult}
import gleam/erlang/process.{send} as _

pub fn messages_set_the_count() -> Result(AssertionResult, String) {
  let counter = start_counter()

  send(counter, Increment)
  send(counter, SetCount(10))

  get_count(counter)
  |> should
  |> be_equal(10)
  |> or_fail_with("expected counter to be 10 after SetCount")
}
