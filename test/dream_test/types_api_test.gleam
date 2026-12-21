import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/types.{
  type HookFailure, type TestResult, AfterAllHook, AfterAllSuitesHook,
  AfterEachHook, AfterEachSuiteHook, AfterEachTestHook, AssertionFailed,
  AssertionFailure, AssertionOk, BeforeAllHook, BeforeAllSuitesHook,
  BeforeEachSuiteHook, ContextSetupHook, ContextTeardownHook, Failed,
  MatchFailed, MatchOk, Passed, Pending, ReporterCrash, SetupFailed, Skipped,
  TeardownFailed, TestResult, TimedOut, Tree, Unit, failed, full_name,
  is_failure, report_hook_failures, report_reporter_crashes, report_tests,
  run_report, setup_hook_name, status_from_failures, teardown_hook_name,
  to_assertion_result,
}
import dream_test/unit.{describe, it}
import gleam/list.{filter, map}
import gleam/option.{None}

pub fn tests() {
  describe("dream_test/types", [
    it("to_assertion_result converts match results to assertion results", fn() {
      to_assertion_result(MatchOk(1))
      |> should
      |> be_equal(AssertionOk)
      |> or_fail_with("MatchOk should map to AssertionOk")
    }),

    it("to_assertion_result preserves failures", fn() {
      let failure =
        AssertionFailure(operator: "op", message: "msg", payload: None)

      to_assertion_result(MatchFailed(failure))
      |> should
      |> be_equal(AssertionFailed(failure))
      |> or_fail_with("MatchFailed should map to AssertionFailed(failure)")
    }),

    it("tree builds a Tree with a top-level Group", fn() {
      let tree = types.tree("r", Nil, [])
      let Tree(initial: initial, name: _, tags: _, tests: _) = tree

      initial
      |> should
      |> be_equal(Nil)
      |> or_fail_with("the initial value should be kept")
    }),

    it("tree keeps the name, no tags and the tests", fn() {
      let tree = types.tree("r", Nil, [])

      #(tree.name, tree.tags, tree.tests)
      |> should
      |> be_equal(#("r", [], []))
      |> or_fail_with("expected the name r, no tags and no tests")
    }),

    it("full_name gives the group names, then the test name", fn() {
      full_name(["Cart", "totals"], "adds tax")
      |> should
      |> be_equal(["Cart", "totals", "adds tax"])
      |> or_fail_with("full_name should end with the test name")
    }),

    it("full_name gives the test name alone for no groups", fn() {
      full_name([], "adds tax")
      |> should
      |> be_equal(["adds tax"])
      |> or_fail_with("full_name should hold only the test name")
    }),

    it("status_from_failures returns Passed for empty failures", fn() {
      status_from_failures([])
      |> should
      |> be_equal(Passed)
      |> or_fail_with("empty failures should be Passed")
    }),

    it("status_from_failures returns Failed for non-empty failures", fn() {
      let failure =
        AssertionFailure(operator: "op", message: "msg", payload: None)

      status_from_failures([failure])
      |> should
      |> be_equal(Failed)
      |> or_fail_with("non-empty failures should be Failed")
    }),

    it("run_report keeps the tests", fn() {
      run_report(
        tests: [passed_result()],
        hook_failures: [],
        reporter_crashes: [],
      )
      |> report_tests
      |> should
      |> be_equal([passed_result()])
      |> or_fail_with("report_tests should give the tests")
    }),

    it("run_report keeps the hook failures", fn() {
      run_report(
        tests: [],
        hook_failures: [cleanup_failure()],
        reporter_crashes: [],
      )
      |> report_hook_failures
      |> should
      |> be_equal([cleanup_failure()])
      |> or_fail_with("report_hook_failures should give the failures")
    }),

    it("failed is False when every test passed and no teardown failed", fn() {
      run_report(
        tests: [passed_result()],
        hook_failures: [],
        reporter_crashes: [],
      )
      |> failed
      |> should
      |> be_equal(False)
      |> or_fail_with("a clean run should not fail")
    }),

    it("failed is True for a teardown failure only", fn() {
      run_report(
        tests: [passed_result()],
        hook_failures: [
          cleanup_failure(),
        ],
        reporter_crashes: [],
      )
      |> failed
      |> should
      |> be_equal(True)
      |> or_fail_with("a teardown failure should fail the run")
    }),

    it("failed is True for a test that failed", fn() {
      run_report(
        tests: [TestResult(..passed_result(), status: TimedOut)],
        hook_failures: [],
        reporter_crashes: [],
      )
      |> failed
      |> should
      |> be_equal(True)
      |> or_fail_with("a timed-out test should fail the run")
    }),

    it("run_report keeps the crashed reporters in list order", fn() {
      run_report(tests: [passed_result()], hook_failures: [], reporter_crashes: [
        ReporterCrash(position: 1, reason: "error:first"),
        ReporterCrash(position: 3, reason: "error:second"),
      ])
      |> report_reporter_crashes
      |> should
      |> be_equal([
        ReporterCrash(position: 1, reason: "error:first"),
        ReporterCrash(position: 3, reason: "error:second"),
      ])
      |> or_fail_with("expected both crashes, in the order that they came")
    }),

    it("failed is True for a crashed reporter only", fn() {
      run_report(tests: [passed_result()], hook_failures: [], reporter_crashes: [
        ReporterCrash(position: 1, reason: "error:badarith"),
      ])
      |> failed
      |> should
      |> be_equal(True)
      |> or_fail_with("a crashed reporter should fail the run")
    }),

    it("is_failure is True for Failed, SetupFailed and TimedOut", fn() {
      [
        Passed,
        Failed,
        Skipped,
        Pending,
        TimedOut,
        SetupFailed,
      ]
      |> filter(is_failure)
      |> should
      |> be_equal([Failed, TimedOut, SetupFailed])
      |> or_fail_with("only the three failure statuses should be failures")
    }),

    it("teardown_hook_name gives the name of each teardown hook", fn() {
      [
        AfterEachTestHook,
        AfterEachHook,
        AfterAllHook,
        AfterEachSuiteHook,
        AfterAllSuitesHook,
        ContextTeardownHook,
      ]
      |> map(teardown_hook_name)
      |> should
      |> be_equal([
        "after_each_test", "after_each", "after_all", "after_each_suite",
        "after_all_suites", "context teardown",
      ])
      |> or_fail_with("each hook should have its builder name")
    }),

    it("setup_hook_name gives the name of each setup hook of a scope", fn() {
      [
        BeforeAllHook,
        BeforeEachSuiteHook,
        BeforeAllSuitesHook,
        ContextSetupHook,
      ]
      |> map(setup_hook_name)
      |> should
      |> be_equal([
        "before_all", "before_each_suite", "before_all_suites", "context setup",
      ])
      |> or_fail_with("each setup hook should have its builder name")
    }),
  ])
}

fn passed_result() -> TestResult {
  TestResult(
    name: "adds",
    groups: ["root"],
    status: Passed,
    duration_ms: 0,
    tags: [],
    failures: [],
    kind: Unit,
  )
}

fn cleanup_failure() -> HookFailure {
  TeardownFailed(hook: AfterAllHook, path: ["root"], message: "no cleanup")
}
