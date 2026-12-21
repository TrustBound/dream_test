import dream_test/matchers.{match_snapshot, require_match, should}
import dream_test/reporters/gherkin.{format}
import dream_test/types.{
  type TestResult, GherkinScenario, Passed, TestResult, run_report,
}
import dream_test/unit.{describe, it}
import gleam/option.{None, Some}

pub fn tests() {
  describe("Gherkin formatting", [
    it("format returns a report string", fn() {
      // Act
      let actual_value =
        format(
          run_report(
            tests: sample_results(),
            hook_failures: [],
            reporter_crashes: [],
          ),
        )

      // Assert
      actual_value
      |> should
      |> match_snapshot("./test/snapshots/gherkin_format_report.snap")
      |> require_match("expected formatted report snapshot match")
    }),
  ])
}

fn sample_results() -> List(TestResult) {
  [
    TestResult(
      name: "Scenario A",
      groups: ["Example Feature"],
      status: Passed,
      duration_ms: 0,
      tags: [],
      failures: [],
      kind: GherkinScenario(
        scenario_id: "example",
        feature: Some("Example Feature"),
        rule: None,
      ),
    ),
  ]
}
