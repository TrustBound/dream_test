import dream_test/matchers.{match_between, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn five_is_between_one_and_ten() -> Result(AssertionResult, String) {
  5
  |> should
  |> match_between(1, 10)
  |> require_match("expected 5 to be between 1 and 10")
}
