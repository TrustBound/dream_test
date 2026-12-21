import dream_test/matchers.{match_greater_than_float, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn half_is_greater_than_zero() -> Result(AssertionResult, String) {
  0.5
  |> should
  |> match_greater_than_float(0.0)
  |> require_match("expected 0.5 to be greater than 0.0")
}
