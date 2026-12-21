import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult, failed, run_report}

pub fn empty_run_fails() -> Result(AssertionResult, String) {
  run_report(tests: [], hook_failures: [], reporter_crashes: [])
  |> failed
  |> should
  |> match_equal(True)
  |> require_match("a run with no test should fail")
}
