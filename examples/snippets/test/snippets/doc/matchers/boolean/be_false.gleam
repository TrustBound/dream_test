import dream_test/matchers.{match_false, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn false_is_false() -> Result(AssertionResult, String) {
  False
  |> should
  |> match_false()
  |> require_match("expected False")
}
