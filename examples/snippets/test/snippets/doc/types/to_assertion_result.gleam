import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{
  type AssertionResult, AssertionOk, MatchOk, build_assertion_result,
}

pub fn match_ok_becomes_assertion_ok() -> Result(AssertionResult, String) {
  build_assertion_result(MatchOk(1))
  |> should
  |> match_equal(AssertionOk)
  |> require_match("expected MatchOk -> AssertionOk")
}
