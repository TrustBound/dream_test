import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/types.{
  type AssertionResult, allow_no_tests, failed, run_report,
}

pub fn allowed_empty_run_passes() -> Result(AssertionResult, String) {
  run_report(tests: [], hook_failures: [], reporter_crashes: [])
  |> allow_no_tests
  |> failed
  |> should
  |> be_equal(False)
  |> or_fail_with("an allowed empty run should not fail")
}
