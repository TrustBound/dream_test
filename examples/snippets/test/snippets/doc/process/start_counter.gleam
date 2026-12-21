import dream_test/matchers.{match_equal, require_match, should}
import dream_test/process.{
  format_start_error, get_count, increment, start_counter,
}
import dream_test/types.{type AssertionResult}
import gleam/result.{map_error, try}

pub fn two_increments_count_two() -> Result(AssertionResult, String) {
  use counter <- try(start_counter() |> map_error(format_start_error))
  increment(counter)
  increment(counter)

  get_count(counter)
  |> should
  |> match_equal(2)
  |> require_match("expected counter to be 2")
}
