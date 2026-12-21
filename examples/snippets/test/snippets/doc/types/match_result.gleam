import dream_test/matchers.{match_equal, match_some, require_match, should}
import dream_test/types.{type AssertionResult}
import gleam/option.{Some}

pub fn some_holds_forty_two() -> Result(AssertionResult, String) {
  Some(42)
  |> should
  |> match_some()
  |> match_equal(42)
  |> require_match("expected Some(42)")
}
