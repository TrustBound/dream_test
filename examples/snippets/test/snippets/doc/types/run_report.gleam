import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/types.{type AssertionResult, failed, run_report}

pub fn empty_run_fails() -> Result(AssertionResult, String) {
  run_report(tests: [], hook_failures: [], reporter_crashes: [])
  |> failed
  |> should
  |> be_equal(True)
  |> or_fail_with("a run with no test should fail")
}
