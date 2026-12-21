import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{
  type AssertionResult, has_failed_without_tests, run_report,
}

pub fn empty_run_failed_with_no_tests() -> Result(AssertionResult, String) {
  run_report(tests: [], hook_failures: [], reporter_crashes: [])
  |> has_failed_without_tests
  |> should
  |> match_equal(True)
  |> require_match("a run with no test should fail with no tests")
}
