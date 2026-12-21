import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult, get_hook_failures, run_report}

pub fn empty_run_has_no_hook_failures() -> Result(AssertionResult, String) {
  run_report(tests: [], hook_failures: [], reporter_crashes: [])
  |> get_hook_failures
  |> should
  |> match_equal([])
  |> require_match("an empty run should have no hook failures")
}
