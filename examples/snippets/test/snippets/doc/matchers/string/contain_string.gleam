import dream_test/matchers.{match_substring, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn greeting_contains_world() -> Result(AssertionResult, String) {
  "hello world"
  |> should
  |> match_substring("world")
  |> require_match("expected substring match")
}
