import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd.{report}
import dream_test/types.{
  type AssertionResult, type TestResult, Passed, TestResult, Unit, run_report,
}
import gleam/erlang/process.{new_subject, receive, send}
import gleam/result.{replace_error, try}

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

pub fn report_writes_the_text() -> Result(AssertionResult, String) {
  let subject = new_subject()
  let _report =
    report(
      run_report(
        tests: [passing_result()],
        hook_failures: [],
        reporter_crashes: [],
      ),
      send(subject, _),
    )

  use text <- try(
    receive(subject, within: 100)
    |> replace_error("expected the report to write its text"),
  )

  text
  |> should
  |> match_equal(
    "Example Suite\n  ✓ passes\n\nSummary: 1 run, 0 failed, 1 passed in 0ms\n",
  )
  |> require_match("expected the written report")
}
