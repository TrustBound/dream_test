import dream_test/matchers.{match_absence, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn list_does_not_contain_d() -> Result(AssertionResult, String) {
  ["a", "b", "c"]
  |> should
  |> match_absence("d")
  |> require_match("expected list to not contain \"d\"")
}
