import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/summary.{Counts, count, format, format_in_color}
import dream_test/types.{
  type RunReport, type Status, type TestResult, AfterAllHook, BeforeAllHook,
  Failed, Passed, Pending, SetupFailed, SetupStopped, Skipped, TeardownFailed,
  TestResult, TimedOut, Unit, run_report, set_allow_no_tests,
}
import dream_test/unit.{describe, it}
import fixtures/test_results.{report_of, report_with_cleanup_failure}

pub fn tests() {
  describe("dream_test/reporters/summary", [
    it("count gives the number of results with each status", fn() {
      // Act
      let actual_value = count(report_of(one_of_each_status()))

      // Assert
      actual_value
      |> should
      |> match_equal(Counts(
        run: 6,
        passed: 1,
        failed: 1,
        skipped: 1,
        pending: 1,
        timed_out: 1,
        setup_failed: 1,
        teardown_failed: 0,
        setup_stopped: 0,
        duration_ms: 21,
      ))
      |> require_match("each status should have a count of 1")
    }),
    it("count gives zero counts for no results", fn() {
      // Act
      let actual_value = count(report_of([]))

      // Assert
      actual_value
      |> should
      |> match_equal(Counts(
        run: 0,
        passed: 0,
        failed: 0,
        skipped: 0,
        pending: 0,
        timed_out: 0,
        setup_failed: 0,
        teardown_failed: 0,
        setup_stopped: 0,
        duration_ms: 0,
      ))
      |> require_match("no results should give zero counts")
    }),
    it("format gives only run, failed and passed when nothing else", fn() {
      // Act
      let actual_value =
        format(report_of([result(Passed, 5), result(Failed, 7)]))

      // Assert
      actual_value
      |> should
      |> match_equal("Summary: 2 run, 1 failed, 1 passed in 12ms\n")
      |> require_match("the line should have no extra counts")
    }),
    it("format adds the extra counts in status order", fn() {
      // Act
      let actual_value = format(report_of(one_of_each_status()))

      // Assert
      actual_value
      |> should
      |> match_equal(
        "Summary: 6 run, 1 failed, 1 passed, 1 skipped, 1 pending, 1 timed out, 1 setup failed in 21ms\n",
      )
      |> require_match("the extra counts should follow the status order")
    }),
    it("format_in_color adds the colour codes", fn() {
      // Act
      let actual_value =
        format_in_color(
          report_of([
            result(Passed, 5),
            result(Skipped, 7),
          ]),
        )

      // Assert
      actual_value
      |> should
      |> match_equal(
        "\u{1b}[1m\u{1b}[36mSummary: \u{1b}[0m\u{1b}[0m\u{1b}[36m2\u{1b}[0m run, \u{1b}[31m0\u{1b}[0m failed, \u{1b}[32m1\u{1b}[0m passed, \u{1b}[33m1\u{1b}[0m\u{1b}[2m skipped\u{1b}[0m in \u{1b}[36m12ms\u{1b}[0m\n",
      )
      |> require_match("each part should have its colour")
    }),
    it("count gives the number of teardown failures", fn() {
      // Act
      let actual_value = count(report_with_cleanup_failure([result(Passed, 5)]))

      // Assert
      actual_value
      |> should
      |> match_equal(Counts(
        run: 1,
        passed: 1,
        failed: 0,
        skipped: 0,
        pending: 0,
        timed_out: 0,
        setup_failed: 0,
        teardown_failed: 1,
        setup_stopped: 0,
        duration_ms: 5,
      ))
      |> require_match("one teardown failure should give a count of 1")
    }),
    it("format adds the teardown failures after the status counts", fn() {
      // Act
      let actual_value =
        format(
          report_with_cleanup_failure([
            result(Passed, 5),
            result(SetupFailed, 7),
          ]),
        )

      // Assert
      actual_value
      |> should
      |> match_equal(
        "Summary: 2 run, 0 failed, 1 passed, 1 setup failed, 1 teardown failed in 12ms\n",
      )
      |> require_match("the line should end with the teardown failures")
    }),
    it("format counts failed teardown hooks and stopped setups apart", fn() {
      // Act
      let actual_value =
        format(teardown_failed_and_setup_stopped() |> set_allow_no_tests)

      // Assert
      actual_value
      |> should
      |> match_equal(
        "Summary: 0 run, 0 failed, 0 passed, 1 teardown failed, 1 setup stopped in 0ms\n",
      )
      |> require_match("a stopped setup should not count as a failed hook")
    }),
    it("format_in_color shows the teardown failures in red", fn() {
      // Act
      let actual_value =
        format_in_color(report_with_cleanup_failure([]) |> set_allow_no_tests)

      // Assert
      actual_value
      |> should
      |> match_equal(
        "\u{1b}[1m\u{1b}[36mSummary: \u{1b}[0m\u{1b}[0m\u{1b}[36m0\u{1b}[0m run, \u{1b}[31m0\u{1b}[0m failed, \u{1b}[32m0\u{1b}[0m passed, \u{1b}[31m1\u{1b}[0m\u{1b}[2m teardown failed\u{1b}[0m in \u{1b}[36m0ms\u{1b}[0m\n",
      )
      |> require_match("the teardown count should be red")
    }),
  ])
}

/// A report with one failed teardown hook and one stopped setup.
fn teardown_failed_and_setup_stopped() -> RunReport {
  run_report(
    tests: [],
    hook_failures: [
      TeardownFailed(hook: AfterAllHook, path: ["root"], message: "no cleanup"),
      SetupStopped(
        setup: BeforeAllHook,
        path: ["root"],
        reason: "Boom",
        not_run: [],
      ),
    ],
    reporter_crashes: [],
  )
}

fn one_of_each_status() -> List(TestResult) {
  [
    result(Passed, 1),
    result(Failed, 2),
    result(Skipped, 3),
    result(Pending, 4),
    result(TimedOut, 5),
    result(SetupFailed, 6),
  ]
}

fn result(status: Status, duration_ms: Int) -> TestResult {
  TestResult(
    name: "test",
    groups: [],
    status: status,
    duration_ms: duration_ms,
    tags: [],
    failures: [],
    kind: Unit,
  )
}
