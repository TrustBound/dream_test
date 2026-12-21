import dream_test/matchers.{match_in_range, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn ten_is_in_range_zero_to_one_hundred() -> Result(AssertionResult, String) {
  10
  |> should
  |> match_in_range(0, 100)
  |> require_match("expected 10 to be in range 0..100")
}
