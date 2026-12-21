import dream_test/matchers.{require_match, should, start_with}
import dream_test/types.{type AssertionResult}

pub fn greeting_starts_with_hello() -> Result(AssertionResult, String) {
  "hello world"
  |> should
  |> start_with("hello")
  |> require_match("expected string to start with \"hello\"")
}
