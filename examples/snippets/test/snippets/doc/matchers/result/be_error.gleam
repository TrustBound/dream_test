import dream_test/matchers.{match_equal, match_error, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn error_holds_nope() -> Result(AssertionResult, String) {
  Error("nope")
  |> should
  |> match_error()
  |> match_equal("nope")
  |> require_match("expected Error(\"nope\")")
}
