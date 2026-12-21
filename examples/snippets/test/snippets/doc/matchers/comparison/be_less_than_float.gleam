import dream_test/matchers.{match_less_than_float, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn half_is_less_than_one() -> Result(AssertionResult, String) {
  0.5
  |> should
  |> match_less_than_float(1.0)
  |> require_match("expected 0.5 to be less than 1.0")
}
