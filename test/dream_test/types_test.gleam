import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{
  type HookFailure, type TestResult, AfterAllHook, AfterAllSuitesHook,
  AfterEachHook, AfterEachSuiteHook, AfterEachTestHook, AssertionFailed,
  AssertionFailure, AssertionOk, BeforeAllHook, BeforeAllSuitesHook,
  BeforeEachSuiteHook, ContextSetupHook, ContextTeardownHook, Failed,
  MatchFailed, MatchOk, Passed, Pending, ReporterCrash, SetupFailed, Skipped,
  TeardownFailed, TestResult, TimedOut, Tree, Unit, build_assertion_result,
  failed, get_full_name, get_hook_failures, get_reporter_crashes,
  get_setup_hook_name, get_status_from_failures, get_teardown_hook_name,
  get_tests, is_failure, run_report,
}
import dream_test/unit.{describe, it}
import gleam/list.{filter, map}
import gleam/option.{None}

pub fn tests() {
  describe("dream_test/types", [
    it(
      "build_assertion_result converts match results to assertion results",
      fn() {
        // Act
        let actual_value = build_assertion_result(MatchOk(1))

        // Assert
        actual_value
        |> should
        |> match_equal(AssertionOk)
        |> require_match("MatchOk should map to AssertionOk")
      },
    ),

    it("build_assertion_result preserves failures", fn() {
      // Arrange
      let failure =
        AssertionFailure(operator: "op", message: "msg", payload: None)

      // Act
      let actual_value = build_assertion_result(MatchFailed(failure))

      // Assert
      actual_value
      |> should
      |> match_equal(AssertionFailed(failure))
      |> require_match("MatchFailed should map to AssertionFailed(failure)")
    }),

    it("tree builds a Tree with a top-level Group", fn() {
      // Arrange
      let tree = types.tree("r", Nil, [])

      // Act
      let Tree(initial: initial, name: _, tags: _, tests: _) = tree

      // Assert
      initial
      |> should
      |> match_equal(Nil)
      |> require_match("the initial value should be kept")
    }),

    it("tree keeps the name, no tags and the tests", fn() {
      // Arrange
      let tree = types.tree("r", Nil, [])

      // Act
      let actual_value = #(tree.name, tree.tags, tree.tests)

      // Assert
      actual_value
      |> should
      |> match_equal(#("r", [], []))
      |> require_match("expected the name r, no tags and no tests")
    }),

    it("get_full_name gives the group names, then the test name", fn() {
      // Act
      let actual_value = get_full_name(["Cart", "totals"], "adds tax")

      // Assert
      actual_value
      |> should
      |> match_equal(["Cart", "totals", "adds tax"])
      |> require_match("full_name should end with the test name")
    }),

    it("get_full_name gives the test name alone for no groups", fn() {
      // Act
      let actual_value = get_full_name([], "adds tax")

      // Assert
      actual_value
      |> should
      |> match_equal(["adds tax"])
      |> require_match("full_name should hold only the test name")
    }),

    it("get_status_from_failures returns Passed for empty failures", fn() {
      // Act
      let actual_value = get_status_from_failures([])

      // Assert
      actual_value
      |> should
      |> match_equal(Passed)
      |> require_match("empty failures should be Passed")
    }),

    it("get_status_from_failures returns Failed for non-empty failures", fn() {
      // Arrange
      let failure =
        AssertionFailure(operator: "op", message: "msg", payload: None)

      // Act
      let actual_value = get_status_from_failures([failure])

      // Assert
      actual_value
      |> should
      |> match_equal(Failed)
      |> require_match("non-empty failures should be Failed")
    }),

    it("run_report keeps the tests", fn() {
      // Act
      let actual_value =
        run_report(
          tests: [passed_result()],
          hook_failures: [],
          reporter_crashes: [],
        )
        |> get_tests

      // Assert
      actual_value
      |> should
      |> match_equal([passed_result()])
      |> require_match("report_tests should give the tests")
    }),

    it("run_report keeps the hook failures", fn() {
      // Act
      let actual_value =
        run_report(
          tests: [],
          hook_failures: [cleanup_failure()],
          reporter_crashes: [],
        )
        |> get_hook_failures

      // Assert
      actual_value
      |> should
      |> match_equal([cleanup_failure()])
      |> require_match("report_hook_failures should give the failures")
    }),

    it("failed is False when every test passed and no teardown failed", fn() {
      // Act
      let actual_value =
        run_report(
          tests: [passed_result()],
          hook_failures: [],
          reporter_crashes: [],
        )
        |> failed

      // Assert
      actual_value
      |> should
      |> match_equal(False)
      |> require_match("a clean run should not fail")
    }),

    it("failed is True for a teardown failure only", fn() {
      // Act
      let actual_value =
        run_report(
          tests: [passed_result()],
          hook_failures: [
            cleanup_failure(),
          ],
          reporter_crashes: [],
        )
        |> failed

      // Assert
      actual_value
      |> should
      |> match_equal(True)
      |> require_match("a teardown failure should fail the run")
    }),

    it("failed is True for a test that failed", fn() {
      // Act
      let actual_value =
        run_report(
          tests: [TestResult(..passed_result(), status: TimedOut)],
          hook_failures: [],
          reporter_crashes: [],
        )
        |> failed

      // Assert
      actual_value
      |> should
      |> match_equal(True)
      |> require_match("a timed-out test should fail the run")
    }),

    it("run_report keeps the crashed reporters in list order", fn() {
      // Act
      let actual_value =
        run_report(
          tests: [passed_result()],
          hook_failures: [],
          reporter_crashes: [
            ReporterCrash(position: 1, reason: "error:first"),
            ReporterCrash(position: 3, reason: "error:second"),
          ],
        )
        |> get_reporter_crashes

      // Assert
      actual_value
      |> should
      |> match_equal([
        ReporterCrash(position: 1, reason: "error:first"),
        ReporterCrash(position: 3, reason: "error:second"),
      ])
      |> require_match("expected both crashes, in the order that they came")
    }),

    it("failed is True for a crashed reporter only", fn() {
      // Act
      let actual_value =
        run_report(
          tests: [passed_result()],
          hook_failures: [],
          reporter_crashes: [
            ReporterCrash(position: 1, reason: "error:badarith"),
          ],
        )
        |> failed

      // Assert
      actual_value
      |> should
      |> match_equal(True)
      |> require_match("a crashed reporter should fail the run")
    }),

    it("is_failure is True for Failed, SetupFailed and TimedOut", fn() {
      // Act
      let actual_value =
        [
          Passed,
          Failed,
          Skipped,
          Pending,
          TimedOut,
          SetupFailed,
        ]
        |> filter(is_failure)

      // Assert
      actual_value
      |> should
      |> match_equal([Failed, TimedOut, SetupFailed])
      |> require_match("only the three failure statuses should be failures")
    }),

    it("get_teardown_hook_name gives the name of each teardown hook", fn() {
      // Act
      let actual_value =
        [
          AfterEachTestHook,
          AfterEachHook,
          AfterAllHook,
          AfterEachSuiteHook,
          AfterAllSuitesHook,
          ContextTeardownHook,
        ]
        |> map(get_teardown_hook_name)

      // Assert
      actual_value
      |> should
      |> match_equal([
        "after_each_test", "after_each", "after_all", "after_each_suite",
        "after_all_suites", "context teardown",
      ])
      |> require_match("each hook should have its builder name")
    }),

    it("get_setup_hook_name gives the name of each setup hook of a scope", fn() {
      // Act
      let actual_value =
        [
          BeforeAllHook,
          BeforeEachSuiteHook,
          BeforeAllSuitesHook,
          ContextSetupHook,
        ]
        |> map(get_setup_hook_name)

      // Assert
      actual_value
      |> should
      |> match_equal([
        "before_all", "before_each_suite", "before_all_suites", "context setup",
      ])
      |> require_match("each setup hook should have its builder name")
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
