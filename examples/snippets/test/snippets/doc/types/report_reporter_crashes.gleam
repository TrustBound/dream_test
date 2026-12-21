import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult, get_reporter_crashes, run_report}

pub fn empty_run_has_no_crashed_reporters() -> Result(AssertionResult, String) {
  run_report(tests: [], hook_failures: [], reporter_crashes: [])
  |> get_reporter_crashes
  |> should
  |> match_equal([])
  |> require_match("an empty run should have no crashed reporters")
}
