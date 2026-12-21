import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd.{format_summary_only}
import dream_test/types.{
  type AssertionResult, type TestResult, Passed, TestResult, Unit, run_report,
}

pub fn passing_result() -> TestResult {
  TestResult(
    name: "passes",
    groups: ["Example Suite"],
    status: Passed,
    duration_ms: 0,
    tags: [],
    failures: [],
    kind: Unit,
  )
}

pub fn summary_counts_the_passing_test() -> Result(AssertionResult, String) {
  let summary =
    format_summary_only(
      run_report(
        tests: [passing_result()],
        hook_failures: [],
        reporter_crashes: [],
      ),
    )

  summary
  |> should
  |> match_equal("Summary: 1 run, 0 failed, 1 passed in 0ms\n")
  |> require_match("expected the summary line")
}
