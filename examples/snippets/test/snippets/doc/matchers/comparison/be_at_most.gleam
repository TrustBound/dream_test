import dream_test/matchers.{match_at_most, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn ten_is_at_most_ten() -> Result(AssertionResult, String) {
  10
  |> should
  |> match_at_most(10)
  |> require_match("expected 10 to be at most 10")
}
