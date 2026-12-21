import dream_test/matchers.{match_unequal, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn sum_does_not_equal_three() -> Result(AssertionResult, String) {
  10 + 3
  |> should
  |> match_unequal(3)
  |> require_match("10 + 3 should not equal 3")
}
