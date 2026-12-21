import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult, SetupFailed, is_failure}

pub fn setup_failed_is_a_failure() -> Result(AssertionResult, String) {
  is_failure(SetupFailed)
  |> should
  |> match_equal(True)
  |> require_match("SetupFailed should be a failure")
}
