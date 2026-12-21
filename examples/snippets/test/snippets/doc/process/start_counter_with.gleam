import dream_test/matchers.{match_equal, require_match, should}
import dream_test/process.{
  decrement, format_start_error, get_count, start_counter_with,
}
import dream_test/types.{type AssertionResult}
import gleam/result.{map_error, try}

pub fn decrement_from_ten_gives_nine() -> Result(AssertionResult, String) {
  use counter <- try(start_counter_with(10) |> map_error(format_start_error))
  decrement(counter)

  get_count(counter)
  |> should
  |> match_equal(9)
  |> require_match("expected counter to be 9 after decrement")
}
