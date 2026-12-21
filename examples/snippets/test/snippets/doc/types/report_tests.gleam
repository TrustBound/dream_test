import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult, get_tests, run_report}

pub fn empty_run_has_no_tests() -> Result(AssertionResult, String) {
  run_report(tests: [], hook_failures: [], reporter_crashes: [])
  |> get_tests
  |> should
  |> match_equal([])
  |> require_match("an empty run should have no tests")
}
