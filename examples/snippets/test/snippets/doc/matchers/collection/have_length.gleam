import dream_test/matchers.{match_length, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn list_has_three_items() -> Result(AssertionResult, String) {
  [1, 2, 3]
  |> should
  |> match_length(3)
  |> require_match("expected list length 3")
}
