//// Test fixtures for creating TestResult instances.

import dream_test/types.{
  type HookFailure, type RunReport, type Status, type TestResult, AfterAllHook,
  TeardownFailed, TestResult, Unit, run_report,
}

/// Create a simple test result with the given name and status.
pub fn make_test(name: String, status: Status) -> TestResult {
  TestResult(
    name: name,
    groups: [],
    status: status,
    duration_ms: 0,
    tags: [],
    failures: [],
    kind: Unit,
  )
}

/// Create a test result with a specific duration.
pub fn make_test_with_duration(
  name: String,
  status: Status,
  duration_ms: Int,
) -> TestResult {
  TestResult(
    name: name,
    groups: [],
    status: status,
    duration_ms: duration_ms,
    tags: [],
    failures: [],
    kind: Unit,
  )
}

/// A run report with these test results and no hook failures.
pub fn report_of(results: List(TestResult)) -> RunReport {
  run_report(tests: results, hook_failures: [], reporter_crashes: [])
}

/// A teardown failure of `after_all` in the group `root`.
pub fn cleanup_failure() -> HookFailure {
  TeardownFailed(hook: AfterAllHook, path: ["root"], message: "no cleanup")
}

/// A run report with these test results and the teardown failure of
/// `cleanup_failure`.
pub fn report_with_cleanup_failure(results: List(TestResult)) -> RunReport {
  run_report(
    tests: results,
    hook_failures: [cleanup_failure()],
    reporter_crashes: [],
  )
}
