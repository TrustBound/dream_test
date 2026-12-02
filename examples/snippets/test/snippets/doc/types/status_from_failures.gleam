import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/types.{type AssertionResult, Passed, status_from_failures}

pub fn no_failures_means_passed() -> Result(AssertionResult, String) {
  status_from_failures([])
  |> should
  |> be_equal(Passed)
  |> or_fail_with("expected Passed for empty failures")
}
