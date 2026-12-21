import dream_test/matchers.{match_equal, match_ok, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn ok_holds_hello() -> Result(AssertionResult, String) {
  Ok("hello")
  |> should
  |> match_ok()
  |> match_equal("hello")
  |> require_match("expected Ok(\"hello\")")
}
