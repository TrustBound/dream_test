import dream_test/matchers.{match_equal, require_match, should}
import dream_test/process.{
  Increment, SetCount, format_start_error, get_count, start_counter,
}
import dream_test/types.{type AssertionResult}
import gleam/erlang/process.{send} as _
import gleam/result.{map_error, try}

pub fn messages_set_the_count() -> Result(AssertionResult, String) {
  use counter <- try(start_counter() |> map_error(format_start_error))

  send(counter, Increment)
  send(counter, SetCount(10))

  get_count(counter)
  |> should
  |> match_equal(10)
  |> require_match("expected counter to be 10 after SetCount")
}
