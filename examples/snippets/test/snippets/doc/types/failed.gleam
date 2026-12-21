import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{
  type AssertionResult, AfterAllSuitesHook, TeardownFailed, failed, run_report,
}

pub fn teardown_failure_fails_the_run() -> Result(AssertionResult, String) {
  run_report(
    tests: [],
    hook_failures: [
      TeardownFailed(
        hook: AfterAllSuitesHook,
        path: [],
        message: "could not stop the pool",
      ),
    ],
    reporter_crashes: [],
  )
  |> failed
  |> should
  |> match_equal(True)
  |> require_match("a teardown failure should fail the run")
}
