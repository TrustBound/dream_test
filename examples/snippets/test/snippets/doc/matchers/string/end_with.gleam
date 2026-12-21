import dream_test/matchers.{match_suffix, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn file_name_ends_with_gleam() -> Result(AssertionResult, String) {
  "hello.gleam"
  |> should
  |> match_suffix(".gleam")
  |> require_match("expected .gleam suffix")
}
