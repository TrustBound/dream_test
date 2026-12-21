import dream_test/matchers.{match_greater_than, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn ten_is_greater_than_zero() -> Result(AssertionResult, String) {
  10
  |> should
  |> match_greater_than(0)
  |> require_match("expected 10 to be greater than 0")
}
