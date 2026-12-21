import dream_test/matchers.{match_true, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn true_is_true() -> Result(AssertionResult, String) {
  True
  |> should
  |> match_true()
  |> require_match("expected True")
}
