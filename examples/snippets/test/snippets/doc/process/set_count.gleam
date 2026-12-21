import dream_test/matchers.{match_equal, require_match, should}
import dream_test/process.{
  format_start_error, get_count, set_count, start_counter,
}
import dream_test/types.{type AssertionResult}
import gleam/result.{map_error, try}

pub fn set_count_sets_forty_two() -> Result(AssertionResult, String) {
  use counter <- try(start_counter() |> map_error(format_start_error))
  set_count(counter, 42)

  get_count(counter)
  |> should
  |> match_equal(42)
  |> require_match("expected counter to be 42 after set_count")
}
