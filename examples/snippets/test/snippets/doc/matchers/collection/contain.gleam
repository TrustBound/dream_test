import dream_test/matchers.{contain, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn list_contains_two() -> Result(AssertionResult, String) {
  [1, 2, 3]
  |> should
  |> contain(2)
  |> require_match("expected list to contain 2")
}
