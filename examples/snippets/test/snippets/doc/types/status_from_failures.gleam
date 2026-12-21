import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult, Passed, get_status_from_failures}

pub fn no_failures_means_passed() -> Result(AssertionResult, String) {
  get_status_from_failures([])
  |> should
  |> match_equal(Passed)
  |> require_match("expected Passed for empty failures")
}
