import dream_test/matchers.{match_regex, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn identifier_matches_pattern() -> Result(AssertionResult, String) {
  "user-123"
  |> should
  |> match_regex("^user-\\d+$")
  |> require_match("expected an id like user-123")
}
