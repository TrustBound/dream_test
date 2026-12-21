import dream_test/matchers.{match_none, require_match, should}
import dream_test/types.{type AssertionResult}
import gleam/option.{None}

pub fn none_is_empty() -> Result(AssertionResult, String) {
  None
  |> should
  |> match_none()
  |> require_match("expected None")
}
