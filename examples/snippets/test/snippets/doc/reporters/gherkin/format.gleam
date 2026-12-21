import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/gherkin.{format}
import dream_test/types.{
  type AssertionResult, type TestResult, GherkinScenario, Passed, TestResult,
  run_report,
}
import gleam/option.{None, Some}

pub fn scenario_result() -> TestResult {
  TestResult(
    name: "Adding items",
    groups: ["Shopping Cart"],
    status: Passed,
    duration_ms: 0,
    tags: [],
    failures: [],
    kind: GherkinScenario(
      scenario_id: "cart",
      feature: Some("Shopping Cart"),
      rule: None,
    ),
  )
}

pub fn report_shows_the_feature_and_scenario() -> Result(
  AssertionResult,
  String,
) {
  format(
    run_report(
      tests: [scenario_result()],
      hook_failures: [],
      reporter_crashes: [],
    ),
  )
  |> should
  |> match_equal(
    "Feature: Shopping Cart\n  Scenario: Adding items ✓\n\nSummary: 1 run, 0 failed, 1 passed in 0ms\n",
  )
  |> require_match("expected the formatted report")
}
