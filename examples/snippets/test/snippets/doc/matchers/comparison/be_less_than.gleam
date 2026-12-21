import dream_test/matchers.{match_less_than, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn ten_is_less_than_one_hundred() -> Result(AssertionResult, String) {
  10
  |> should
  |> match_less_than(100)
  |> require_match("expected 10 to be less than 100")
}
