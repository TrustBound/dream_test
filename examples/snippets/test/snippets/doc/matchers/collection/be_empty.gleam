import dream_test/matchers.{match_empty, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn list_is_empty() -> Result(AssertionResult, String) {
  []
  |> should
  |> match_empty()
  |> require_match("expected empty list")
}
