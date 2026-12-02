import dream_test/matchers.{match_snapshot, or_fail_with, should}
import dream_test/reporters/bdd.{format}
import dream_test/types.{type TestResult, Passed, TestResult, Unit, run_report}
import dream_test/unit.{describe, it}

fn sample_results() -> List(TestResult) {
  [
    TestResult(
      name: "passes",
      groups: ["Example Suite"],
      status: Passed,
      duration_ms: 0,
      tags: [],
      failures: [],
      kind: Unit,
    ),
  ]
}

pub fn tests() {
  describe("BDD formatting", [
    it("format returns a report string", fn() {
      let report =
        format(
          run_report(
            tests: sample_results(),
            hook_failures: [],
            reporter_crashes: [],
          ),
        )

      report
      |> should
      |> match_snapshot("./test/snapshots/bdd_format_report.snap")
      |> or_fail_with("expected formatted report snapshot match")
    }),
  ])
}
