import dream_test/reporters/bdd.{render}
import dream_test/reporters/types.{BddReporterConfig, BddSummaryOnly} as _
import dream_test/types.{Passed, TestResult, Unit, run_report}

pub fn summary_of_one_passed_test() -> String {
  let report =
    run_report(
      tests: [
        TestResult(
          name: "starts empty",
          groups: ["Cart"],
          status: Passed,
          duration_ms: 3,
          tags: [],
          failures: [],
          kind: Unit,
        ),
      ],
      hook_failures: [],
      reporter_crashes: [],
    )
  render(
    config: BddReporterConfig(color: False, mode: BddSummaryOnly),
    report: report,
  )
}
