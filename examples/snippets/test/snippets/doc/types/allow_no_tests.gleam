import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{
  type AssertionResult, failed, run_report, set_allow_no_tests,
}

pub fn allowed_empty_run_passes() -> Result(AssertionResult, String) {
  run_report(tests: [], hook_failures: [], reporter_crashes: [])
  |> set_allow_no_tests
  |> failed
  |> should
  |> match_equal(False)
  |> require_match("an allowed empty run should not fail")
}
