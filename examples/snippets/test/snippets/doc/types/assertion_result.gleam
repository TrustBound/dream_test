import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn two_plus_three_is_five() -> Result(AssertionResult, String) {
  2 + 3
  |> should
  |> match_equal(5)
  |> require_match("2 + 3 should equal 5")
}
