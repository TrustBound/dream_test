import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/types.{
  type AssertionResult, AssertionOk, MatchOk, to_assertion_result,
}

pub fn match_ok_becomes_assertion_ok() -> Result(AssertionResult, String) {
  to_assertion_result(MatchOk(1))
  |> should
  |> be_equal(AssertionOk)
  |> or_fail_with("expected MatchOk -> AssertionOk")
}
