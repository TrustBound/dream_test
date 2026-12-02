import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/types.{
  type AssertionResult, report_reporter_crashes, run_report,
}

pub fn empty_run_has_no_crashed_reporters() -> Result(AssertionResult, String) {
  run_report(tests: [], hook_failures: [], reporter_crashes: [])
  |> report_reporter_crashes
  |> should
  |> be_equal([])
  |> or_fail_with("an empty run should have no crashed reporters")
}
