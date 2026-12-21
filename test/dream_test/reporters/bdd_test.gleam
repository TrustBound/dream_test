import dream_test/matchers.{match_equal, match_substring, require_match, should}
import dream_test/reporters/bdd.{
  format, format_incremental, format_incremental_parts_with_test_indent,
  format_incremental_with_test_indent, format_summary_only, render,
  set_failures_only, set_summary_only,
}
import dream_test/reporters/json
import dream_test/reporters/types.{
  type BddOutputMode, Bdd, BddFailuresOnly, BddFull, BddReporterConfig,
  BddSummaryOnly,
} as _
import dream_test/types.{
  type AssertionFailure, type FailurePayload, type Status, type TestKind,
  type TestResult, AssertionFailed, AssertionFailure, AssertionOk,
  BooleanFailure, CollectionFailure, ComparisonFailure, CustomMatcherFailure,
  EqualityFailure, Failed, GherkinScenario, OptionFailure, Passed, Pending,
  ResultFailure, SetupFailed, Skipped, SnapshotFailure, StepFailure,
  StringMatchFailure, TestResult, TimedOut, Unit, set_allow_no_tests,
}
import dream_test/unit.{describe, group, it}
import fixtures/test_results.{report_of, report_with_cleanup_failure}
import gleam/list.{first}
import gleam/option.{None, Some}
import gleam/string.{contains}

pub fn tests() {
  describe("dream_test/reporters/bdd", [
    group("format", [
      it("includes test names", fn() {
        // Act
        let out = format(report_of(sample_results()))

        // Assert
        out
        |> should
        |> match_substring("t1")
        |> match_substring("t2")
        |> require_match("expected both test names")
      }),

      it("renders a basic BDD-style report (exact)", fn() {
        // Arrange
        let passing =
          TestResult(
            name: "adds numbers",
            groups: ["Math"],
            status: Passed,
            duration_ms: 0,
            tags: [],
            failures: [],
            kind: Unit,
          )

        let failure =
          AssertionFailure(
            operator: "equal",
            message: "1 + 2 should equal 3",
            payload: Some(EqualityFailure(actual: "4", expected: "3")),
          )

        let failing =
          TestResult(
            name: "adds numbers incorrectly",
            groups: ["Math"],
            status: Failed,
            duration_ms: 0,
            tags: [],
            failures: [failure],
            kind: Unit,
          )

        let results = [passing, failing]

        let expected =
          "Math\n"
          <> "  ✓ adds numbers\n"
          <> "  ✗ adds numbers incorrectly\n"
          <> "    equal\n"
          <> "      Message: 1 + 2 should equal 3\n"
          <> "      Expected: 3\n"
          <> "      Actual:   4\n"
          <> "    Run it alone: gleam test -- --only \"Math/adds numbers incorrectly\"\n"
          <> "\n"
          <> "Summary: 2 run, 1 failed, 1 passed in 0ms\n"

        // Act
        let actual_value = format(report_of(results))

        // Assert
        actual_value
        |> should
        |> match_equal(expected)
        |> require_match("bdd.format should render a basic BDD-style report")
      }),
    ]),

    group("builders", [
      it("color leaves a JSON reporter as it is", fn() {
        // Act
        let actual_value = bdd.color(json.new())

        // Assert
        actual_value
        |> should
        |> match_equal(json.new())
        |> require_match("color should change only a BDD reporter")
      }),

      it("set_summary_only leaves a JSON reporter as it is", fn() {
        // Act
        let actual_value = set_summary_only(json.new())

        // Assert
        actual_value
        |> should
        |> match_equal(json.new())
        |> require_match("summary_only should change only a BDD reporter")
      }),

      it("set_failures_only leaves a JSON reporter as it is", fn() {
        // Act
        let actual_value = set_failures_only(json.new())

        // Assert
        actual_value
        |> should
        |> match_equal(json.new())
        |> require_match("failures_only should change only a BDD reporter")
      }),

      it("set_failures_only keeps the colour setting", fn() {
        // Act
        let actual_value =
          bdd.new()
          |> bdd.color()
          |> set_failures_only()

        // Assert
        actual_value
        |> should
        |> match_equal(Bdd(config(True, BddFailuresOnly)))
        |> require_match("failures_only should keep colour on")
      }),
    ]),

    group("render", [
      it("writes the hook failures before the summary", fn() {
        // Act
        let actual_value =
          render(
            config(False, BddFull),
            report_with_cleanup_failure([
              result_of(["root"], "adds", Passed, [], Unit),
            ]),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(
          "root\n"
          <> "  ✓ adds\n"
          <> "\n"
          <> "Setup and teardown failures:\n"
          <> "  after_all in root\n"
          <> "    no cleanup\n"
          <> "\n"
          <> "Summary: 1 run, 0 failed, 1 passed, 1 teardown failed in 0ms\n",
        )
        |> require_match("the hook failures should have their own section")
      }),

      it("writes the hook failures in colour", fn() {
        // Act
        let actual_value =
          render(
            config(True, BddFailuresOnly),
            report_with_cleanup_failure([]) |> set_allow_no_tests,
          )

        // Assert
        actual_value
        |> should
        |> match_equal(
          "\n"
          <> "\u{1b}[1m\u{1b}[31mSetup and teardown failures:\u{1b}[0m\u{1b}[0m\n"
          <> "  \u{1b}[31mafter_all in root\u{1b}[0m\n"
          <> "    no cleanup\n"
          <> "\n"
          <> "\u{1b}[1m\u{1b}[36mSummary: \u{1b}[0m\u{1b}[0m\u{1b}[36m0\u{1b}[0m run, \u{1b}[31m0\u{1b}[0m failed, \u{1b}[32m0\u{1b}[0m passed, \u{1b}[31m1\u{1b}[0m\u{1b}[2m teardown failed\u{1b}[0m in \u{1b}[36m0ms\u{1b}[0m\n",
        )
        |> require_match("the teardown section should have colour")
      }),

      it("writes the hook failures in failures-only mode", fn() {
        // Act
        let actual_value =
          render(
            config(False, BddFailuresOnly),
            report_with_cleanup_failure([
              result_of(["root"], "adds", Passed, [], Unit),
            ]),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(
          "\n"
          <> "Setup and teardown failures:\n"
          <> "  after_all in root\n"
          <> "    no cleanup\n"
          <> "\n"
          <> "Summary: 1 run, 0 failed, 1 passed, 1 teardown failed in 0ms\n",
        )
        |> require_match("failures-only mode should show hook failures")
      }),

      it("writes every status without colour", fn() {
        // Act
        let actual_value =
          render(config(False, BddFull), report_of(every_status()))

        // Assert
        actual_value
        |> should
        |> match_equal(
          "s\n"
          <> "  ✓ passes\n"
          <> "  ✗ fails\n"
          <> "    check\n"
          <> "      Message: bad\n"
          <> "      Expected: 2\n"
          <> "      Actual:   1\n"
          <> "    Run it alone: gleam test -- --only \"s/fails\"\n"
          <> "  - skips\n"
          <> "  ~ waits\n"
          <> "  ! times out\n"
          <> "    timeout\n"
          <> "      Message: too slow\n"
          <> "    Run it alone: gleam test -- --only \"s/times out\"\n"
          <> "  ⚠ has no setup\n"
          <> "    before_each\n"
          <> "      Message: no db\n"
          <> "    Run it alone: gleam test -- --only \"s/has no setup\"\n"
          <> "\n"
          <> "Failures:\n"
          <> "s\n"
          <> "  ✗ fails\n"
          <> "    check\n"
          <> "      Message: bad\n"
          <> "      Expected: 2\n"
          <> "      Actual:   1\n"
          <> "    Run it alone: gleam test -- --only \"s/fails\"\n"
          <> "  ! times out\n"
          <> "    timeout\n"
          <> "      Message: too slow\n"
          <> "    Run it alone: gleam test -- --only \"s/times out\"\n"
          <> "  ⚠ has no setup\n"
          <> "    before_each\n"
          <> "      Message: no db\n"
          <> "    Run it alone: gleam test -- --only \"s/has no setup\"\n"
          <> "\n"
          <> "Summary: 6 run, 1 failed, 1 passed, 1 skipped, 1 pending, 1 timed out, 1 setup failed in 0ms\n",
        )
        |> require_match("every status should have its marker and failures")
      }),

      it("writes every status with colour", fn() {
        // Act
        let actual_value =
          render(config(True, BddFull), report_of(every_status()))

        // Assert
        actual_value
        |> should
        |> match_equal(
          "\u{001B}[1m\u{001B}[36ms\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[32m✓\u{001B}[0m passes\n"
          <> "  \u{001B}[31m✗\u{001B}[0m \u{001B}[31mfails\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mcheck\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Message: \u{001B}[0m\u{001B}[31mbad\u{001B}[0m\n"
          <> "  \u{001B}[2m    Expected: \u{001B}[0m\u{001B}[32m2\u{001B}[0m\n"
          <> "  \u{001B}[2m    Actual:   \u{001B}[0m\u{001B}[31m1\u{001B}[0m\n"
          <> "    \u{001B}[2mRun it alone: \u{001B}[0mgleam test -- --only \"s/fails\"\n"
          <> "  \u{001B}[33m-\u{001B}[0m \u{001B}[33mskips\u{001B}[0m\n"
          <> "  \u{001B}[33m~\u{001B}[0m \u{001B}[33mwaits\u{001B}[0m\n"
          <> "  \u{001B}[31m!\u{001B}[0m \u{001B}[31mtimes out\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mtimeout\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Message: \u{001B}[0m\u{001B}[31mtoo slow\u{001B}[0m\n"
          <> "    \u{001B}[2mRun it alone: \u{001B}[0mgleam test -- --only \"s/times out\"\n"
          <> "  \u{001B}[31m⚠\u{001B}[0m \u{001B}[31mhas no setup\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mbefore_each\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Message: \u{001B}[0m\u{001B}[31mno db\u{001B}[0m\n"
          <> "    \u{001B}[2mRun it alone: \u{001B}[0mgleam test -- --only \"s/has no setup\"\n"
          <> "\n"
          <> "\u{001B}[1m\u{001B}[31mFailures:\u{001B}[0m\u{001B}[0m\n"
          <> "\u{001B}[1m\u{001B}[36ms\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[31m✗\u{001B}[0m \u{001B}[31mfails\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mcheck\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Message: \u{001B}[0m\u{001B}[31mbad\u{001B}[0m\n"
          <> "  \u{001B}[2m    Expected: \u{001B}[0m\u{001B}[32m2\u{001B}[0m\n"
          <> "  \u{001B}[2m    Actual:   \u{001B}[0m\u{001B}[31m1\u{001B}[0m\n"
          <> "    \u{001B}[2mRun it alone: \u{001B}[0mgleam test -- --only \"s/fails\"\n"
          <> "  \u{001B}[31m!\u{001B}[0m \u{001B}[31mtimes out\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mtimeout\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Message: \u{001B}[0m\u{001B}[31mtoo slow\u{001B}[0m\n"
          <> "    \u{001B}[2mRun it alone: \u{001B}[0mgleam test -- --only \"s/times out\"\n"
          <> "  \u{001B}[31m⚠\u{001B}[0m \u{001B}[31mhas no setup\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mbefore_each\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Message: \u{001B}[0m\u{001B}[31mno db\u{001B}[0m\n"
          <> "    \u{001B}[2mRun it alone: \u{001B}[0mgleam test -- --only \"s/has no setup\"\n"
          <> "\n"
          <> "\u{001B}[1m\u{001B}[36mSummary: \u{001B}[0m\u{001B}[0m\u{001B}[36m6\u{001B}[0m run, \u{001B}[31m1\u{001B}[0m failed, \u{001B}[32m1\u{001B}[0m passed, \u{001B}[33m1\u{001B}[0m\u{001B}[2m skipped\u{001B}[0m, \u{001B}[33m1\u{001B}[0m\u{001B}[2m pending\u{001B}[0m, \u{001B}[31m1\u{001B}[0m\u{001B}[2m timed out\u{001B}[0m, \u{001B}[31m1\u{001B}[0m\u{001B}[2m setup failed\u{001B}[0m in \u{001B}[36m0ms\u{001B}[0m\n",
        )
        |> require_match("every status should have its colour")
      }),

      it("writes only the failures in set_failures_only mode", fn() {
        // Act
        let actual_value =
          render(config(False, BddFailuresOnly), report_of(every_status()))

        // Assert
        actual_value
        |> should
        |> match_equal(
          "s\n"
          <> "  ✗ fails\n"
          <> "    check\n"
          <> "      Message: bad\n"
          <> "      Expected: 2\n"
          <> "      Actual:   1\n"
          <> "    Run it alone: gleam test -- --only \"s/fails\"\n"
          <> "  ! times out\n"
          <> "    timeout\n"
          <> "      Message: too slow\n"
          <> "    Run it alone: gleam test -- --only \"s/times out\"\n"
          <> "  ⚠ has no setup\n"
          <> "    before_each\n"
          <> "      Message: no db\n"
          <> "    Run it alone: gleam test -- --only \"s/has no setup\"\n"
          <> "\n"
          <> "Summary: 6 run, 1 failed, 1 passed, 1 skipped, 1 pending, 1 timed out, 1 setup failed in 0ms\n",
        )
        |> require_match("only failed, timed out and setup failed tests")
      }),

      it("writes only the summary in set_summary_only mode", fn() {
        // Act
        let actual_value =
          render(config(False, BddSummaryOnly), report_of(every_status()))

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Summary: 6 run, 1 failed, 1 passed, 1 skipped, 1 pending, 1 timed out, 1 setup failed in 0ms\n",
        )
        |> require_match("only the summary line")
      }),

      it("writes the hook failures in set_summary_only mode", fn() {
        // Act
        let actual_value =
          render(
            config(False, BddSummaryOnly),
            report_with_cleanup_failure([
              result_of(["root"], "adds", Passed, [], Unit),
            ]),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(
          "\n"
          <> "Setup and teardown failures:\n"
          <> "  after_all in root\n"
          <> "    no cleanup\n"
          <> "\n"
          <> "Summary: 1 run, 0 failed, 1 passed, 1 teardown failed in 0ms\n",
        )
        |> require_match("summary_only mode should show what failed")
      }),

      it("writes Feature and Scenario for Gherkin results", fn() {
        // Act
        let actual_value =
          render(config(False, BddFull), report_of(gherkin_results()))

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Feature: Cart\n"
          <> "  ✓ Scenario: adds\n"
          <> "  ✗ Scenario: removes\n"
          <> "    check\n"
          <> "      Message: gone\n"
          <> "      Expected: 0\n"
          <> "      Actual:   1\n"
          <> "    Run it alone: gleam test -- --only \"Cart/removes\"\n"
          <> "\n"
          <> "Failures:\n"
          <> "Feature: Cart\n"
          <> "  ✗ Scenario: removes\n"
          <> "    check\n"
          <> "      Message: gone\n"
          <> "      Expected: 0\n"
          <> "      Actual:   1\n"
          <> "    Run it alone: gleam test -- --only \"Cart/removes\"\n"
          <> "\n"
          <> "Summary: 2 run, 1 failed, 1 passed in 0ms\n",
        )
        |> require_match(
          "Gherkin results should have Feature and Scenario labels",
        )
      }),
    ]),

    group("format with hook failures", [
      it("format writes the hook failures before the summary", fn() {
        // Act
        let actual_value =
          format(
            report_with_cleanup_failure([
              result_of(["root"], "adds", Passed, [], Unit),
            ]),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(
          "root\n"
          <> "  ✓ adds\n"
          <> "\n"
          <> "Setup and teardown failures:\n"
          <> "  after_all in root\n"
          <> "    no cleanup\n"
          <> "\n"
          <> "Summary: 1 run, 0 failed, 1 passed, 1 teardown failed in 0ms\n",
        )
        |> require_match("format should show the hook failures")
      }),
    ]),

    group("format", [
      it("writes every failure payload", fn() {
        // Act
        let actual_value =
          format(
            report_of([
              result_of(["p"], "payloads", Failed, every_payload(), Unit),
            ]),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(
          "p\n"
          <> "  ✗ payloads\n"
          <> "    check\n"
          <> "      Expected: False\n"
          <> "      Actual:   True\n"
          <> "    check\n"
          <> "      Expected: True\n"
          <> "      Actual:   False\n"
          <> "    check\n"
          <> "      Expected: Some(_)\n"
          <> "      Actual:   None\n"
          <> "    check\n"
          <> "      Expected: None\n"
          <> "      Actual:   Some(1)\n"
          <> "    check\n"
          <> "      Expected: Ok(_)\n"
          <> "      Actual:   Error(1)\n"
          <> "    check\n"
          <> "      Expected: Error(_)\n"
          <> "      Actual:   Ok(1)\n"
          <> "    check\n"
          <> "      Operation: contain\n"
          <> "      Expected: 2\n"
          <> "      Actual:   [1]\n"
          <> "    check\n"
          <> "      Operator: greater\n"
          <> "      Expected: 2\n"
          <> "      Actual:   1\n"
          <> "    check\n"
          <> "      Operation: start_with\n"
          <> "      Pattern:   x\n"
          <> "      Actual:    abc\n"
          <> "    check\n"
          <> "      Snapshot missing: a.snap\n"
          <> "    check\n"
          <> "      Snapshot: b.snap\n"
          <> "      Expected: old\n"
          <> "      Actual:   new\n"
          <> "    check\n"
          <> "      Description: is even\n"
          <> "      Actual:      7\n"
          <> "    Run it alone: gleam test -- --only \"p/payloads\"\n"
          <> "\n"
          <> "Summary: 1 run, 1 failed, 0 passed in 0ms\n",
        )
        |> require_match("each payload should have its own lines")
      }),

      it("writes every failure payload with colour", fn() {
        // Act
        let actual_value =
          render(
            config(True, BddFailuresOnly),
            report_of([
              result_of(["p"], "payloads", Failed, every_payload(), Unit),
            ]),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(
          "\u{001B}[1m\u{001B}[36mp\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[31m✗\u{001B}[0m \u{001B}[31mpayloads\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mcheck\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Expected: \u{001B}[0m\u{001B}[32mFalse\u{001B}[0m\n"
          <> "  \u{001B}[2m    Actual:   \u{001B}[0m\u{001B}[31mTrue\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mcheck\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Expected: \u{001B}[0m\u{001B}[32mTrue\u{001B}[0m\n"
          <> "  \u{001B}[2m    Actual:   \u{001B}[0m\u{001B}[31mFalse\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mcheck\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Expected: \u{001B}[0m\u{001B}[32mSome(_)\u{001B}[0m\n"
          <> "  \u{001B}[2m    Actual:   \u{001B}[0m\u{001B}[31mNone\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mcheck\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Expected: \u{001B}[0m\u{001B}[32mNone\u{001B}[0m\n"
          <> "  \u{001B}[2m    Actual:   \u{001B}[0m\u{001B}[31mSome(1)\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mcheck\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Expected: \u{001B}[0m\u{001B}[32mOk(_)\u{001B}[0m\n"
          <> "  \u{001B}[2m    Actual:   \u{001B}[0m\u{001B}[31mError(1)\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mcheck\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Expected: \u{001B}[0m\u{001B}[32mError(_)\u{001B}[0m\n"
          <> "  \u{001B}[2m    Actual:   \u{001B}[0m\u{001B}[31mOk(1)\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mcheck\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Operation: \u{001B}[0m\u{001B}[36mcontain\u{001B}[0m\n"
          <> "  \u{001B}[2m    Expected: \u{001B}[0m\u{001B}[32m2\u{001B}[0m\n"
          <> "  \u{001B}[2m    Actual:   \u{001B}[0m\u{001B}[31m[1]\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mcheck\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Operator: \u{001B}[0m\u{001B}[36mgreater\u{001B}[0m\n"
          <> "  \u{001B}[2m    Expected: \u{001B}[0m\u{001B}[32m2\u{001B}[0m\n"
          <> "  \u{001B}[2m    Actual:   \u{001B}[0m\u{001B}[31m1\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mcheck\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Operation: \u{001B}[0m\u{001B}[36mstart_with\u{001B}[0m\n"
          <> "  \u{001B}[2m    Pattern:   \u{001B}[0m\u{001B}[32mx\u{001B}[0m\n"
          <> "  \u{001B}[2m    Actual:    \u{001B}[0m\u{001B}[31mabc\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mcheck\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Snapshot missing: \u{001B}[0m\u{001B}[33ma.snap\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mcheck\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Snapshot: \u{001B}[0m\u{001B}[36mb.snap\u{001B}[0m\n"
          <> "  \u{001B}[2m    Expected: \u{001B}[0m\u{001B}[32mold\u{001B}[0m\n"
          <> "  \u{001B}[2m    Actual:   \u{001B}[0m\u{001B}[31mnew\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mcheck\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Description: \u{001B}[0m\u{001B}[36mis even\u{001B}[0m\n"
          <> "  \u{001B}[2m    Actual:      \u{001B}[0m\u{001B}[31m7\u{001B}[0m\n"
          <> "    \u{001B}[2mRun it alone: \u{001B}[0mgleam test -- --only \"p/payloads\"\n"
          <> "\n"
          <> "\u{001B}[1m\u{001B}[36mSummary: \u{001B}[0m\u{001B}[0m\u{001B}[36m1\u{001B}[0m run, \u{001B}[31m1\u{001B}[0m failed, \u{001B}[32m0\u{001B}[0m passed in \u{001B}[36m0ms\u{001B}[0m\n",
        )
        |> require_match("each payload should have its own colours")
      }),

      it("writes a test with no group at the top level", fn() {
        // Act
        let actual_value =
          format(report_of([result_of([], "alone", Passed, [], Unit)]))

        // Assert
        actual_value
        |> should
        |> match_equal("✓ alone\n\nSummary: 1 run, 0 failed, 1 passed in 0ms\n")
        |> require_match("a test with no group should have no indent")
      }),

      it("sorts a group before the tests of a longer path", fn() {
        // Act
        let actual_value =
          format(
            report_of([
              result_of(["a", "b"], "c", Passed, [], Unit),
              result_of(["a"], "b", Passed, [], Unit),
              result_of(["a"], "b", Skipped, [], Unit),
            ]),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(
          "a\n"
          <> "  ✓ b\n"
          <> "  - b\n"
          <> "  b\n"
          <> "    ✓ c\n"
          <> "\n"
          <> "Summary: 3 run, 0 failed, 2 passed, 1 skipped in 0ms\n",
        )
        |> require_match("the shorter path should come first")
      }),

      it("writes Gherkin results with one summary", fn() {
        // Act
        let actual_value = format(report_of(gherkin_results()))

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Feature: Cart\n"
          <> "  Scenario: adds ✓\n"
          <> "  Scenario: removes ✗\n"
          <> "      ✗ check\n"
          <> "        Message: gone\n"
          <> "        Expected: 0\n"
          <> "        Actual:   1\n"
          <> "      Run it alone: gleam test -- --only \"Cart/removes\"\n"
          <> "\n"
          <> "Summary: 2 run, 1 failed, 1 passed in 0ms\n",
        )
        |> require_match(
          "the Gherkin summary should be replaced by one summary",
        )
      }),

      it("writes unit and Gherkin results together", fn() {
        // Act
        let actual_value =
          format(
            report_of([
              result_of(["Math"], "adds", Passed, [], Unit),
              ..gherkin_results()
            ]),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Math\n"
          <> "  ✓ adds\n"
          <> "Feature: Cart\n"
          <> "  Scenario: adds ✓\n"
          <> "  Scenario: removes ✗\n"
          <> "      ✗ check\n"
          <> "        Message: gone\n"
          <> "        Expected: 0\n"
          <> "        Actual:   1\n"
          <> "      Run it alone: gleam test -- --only \"Cart/removes\"\n"
          <> "\n"
          <> "Summary: 3 run, 1 failed, 2 passed in 0ms\n",
        )
        |> require_match("unit results should come before Gherkin results")
      }),

      it("shows the duration of a slow test", fn() {
        // Act
        let actual_value =
          format(
            report_of([
              TestResult(
                ..result_of(["s"], "slow", Passed, [], Unit),
                duration_ms: 1500,
              ),
            ]),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(
          "s\n  ✓ slow (1.5s)\n\nSummary: 1 run, 0 failed, 1 passed in 1.5s\n",
        )
        |> require_match("a slow test should show its duration")
      }),
    ]),

    it("format_summary_only writes the skipped count without colour", fn() {
      // Act
      let actual_value =
        format_summary_only(
          report_of([
            TestResult(
              name: "later",
              groups: ["suite"],
              status: Skipped,
              duration_ms: 0,
              tags: [],
              failures: [],
              kind: Unit,
            ),
          ]),
        )

      // Assert
      actual_value
      |> should
      |> match_equal("Summary: 1 run, 0 failed, 0 passed, 1 skipped in 0ms\n")
      |> require_match("an uncoloured summary should have no ANSI codes")
    }),

    it("format_summary_only returns a non-empty summary", fn() {
      // Act
      let out = format_summary_only(report_of(sample_results()))

      // Assert
      assert_summary_text(out)
    }),

    it("format_incremental and friends do not crash", fn() {
      // Act
      let actual_value = first(sample_results())

      // Assert
      assert_incremental_format(actual_value)
    }),

    it("report does not crash", fn() {
      // Arrange
      let write = fn(_s: String) { Nil }

      // Act
      bdd.report(report_of(sample_results()), write)

      // Assert
      Ok(AssertionOk)
    }),

    it("bdd.color renders ANSI escapes", fn() {
      // Arrange
      let reporter = bdd.new() |> bdd.color()
      let report = render_sample_results(reporter)

      // Act
      let actual_value = contains(report, "\u{1b}[")

      // Assert
      actual_value
      |> should
      |> match_equal(True)
      |> require_match("expected color control codes")
    }),
    group("diffs and steps", [
      it("shows a line diff for a snapshot of more than one line", fn() {
        // Arrange
        let report =
          report_of([
            result_of(
              ["s"],
              "renders",
              Failed,
              [
                failure(
                  "the receipt should match",
                  SnapshotFailure(
                    actual: "a\nB\nc",
                    expected: "a\nb\nc",
                    snapshot_path: "r.snap",
                    is_missing: False,
                  ),
                ),
              ],
              Unit,
            ),
          ])

        // Act
        let text = format(report)

        // Assert
        text
        |> should
        |> match_equal(
          "s\n"
          <> "  ✗ renders\n"
          <> "    check\n"
          <> "      Message: the receipt should match\n"
          <> "      Snapshot: r.snap\n"
          <> "      Diff (- expected, + actual):\n"
          <> "          a\n"
          <> "        - b\n"
          <> "        + B\n"
          <> "          c\n"
          <> "    Run it alone: gleam test -- --only \"s/renders\"\n"
          <> "\n"
          <> "Summary: 1 run, 1 failed, 0 passed in 0ms\n",
        )
        |> require_match("expected the diff under the snapshot path")
      }),
      it(
        "shows a line diff for an equality failure of more than one line",
        fn() {
          // Arrange
          let report =
            report_of([
              result_of(
                ["s"],
                "compares",
                Failed,
                [
                  failure("", EqualityFailure(actual: "x\nz", expected: "x\ny")),
                ],
                Unit,
              ),
            ])

          // Act
          let text = format(report)

          // Assert
          text
          |> should
          |> match_equal(
            "s\n"
            <> "  ✗ compares\n"
            <> "    check\n"
            <> "      Diff (- expected, + actual):\n"
            <> "          x\n"
            <> "        - y\n"
            <> "        + z\n"
            <> "    Run it alone: gleam test -- --only \"s/compares\"\n"
            <> "\n"
            <> "Summary: 1 run, 1 failed, 0 passed in 0ms\n",
          )
          |> require_match("expected the diff in place of Expected and Actual")
        },
      ),
      it("names the step, its file and its line before the message", fn() {
        // Arrange
        let report =
          report_of([
            result_of(
              ["s"],
              "checks",
              Failed,
              [
                failure(
                  "the total should match",
                  StepFailure(
                    keyword: "Then",
                    text: "the total is 15.00",
                    file: Some("test/cart.feature"),
                    line: Some(7),
                    cause: Some(EqualityFailure(
                      actual: "14.0",
                      expected: "15.0",
                    )),
                  ),
                ),
              ],
              Unit,
            ),
          ])

        // Act
        let text = format(report)

        // Assert
        text
        |> should
        |> match_equal(
          "s\n"
          <> "  ✗ checks\n"
          <> "    check\n"
          <> "      Step: Then the total is 15.00 (test/cart.feature:7)\n"
          <> "      Message: the total should match\n"
          <> "      Expected: 15.0\n"
          <> "      Actual:   14.0\n"
          <> "    Run it alone: gleam test -- --only \"s/checks\"\n"
          <> "\n"
          <> "Summary: 1 run, 1 failed, 0 passed in 0ms\n",
        )
        |> require_match("expected the step line first")
      }),
      it(
        "puts each line of a value of more than one line under its first line",
        fn() {
          // Arrange
          let report =
            report_of([
              result_of(
                ["s"],
                "misses",
                Failed,
                [
                  failure(
                    "No recording matches GET /a\nNearest recording: a.json\n  origin:\n\n  - x\r\n  + y",
                    StepFailure(
                      keyword: "Then",
                      text: "the text is\nlong",
                      file: None,
                      line: None,
                      cause: Some(StringMatchFailure(
                        actual: "one\r\ntwo",
                        pattern: "x\ny",
                        operation: "contain",
                      )),
                    ),
                  ),
                  failure(
                    "plain",
                    CustomMatcherFailure(
                      actual: "7\n8",
                      description: "is even\nand small",
                    ),
                  ),
                ],
                Unit,
              ),
            ])

          // Act
          let text = format(report)

          // Assert
          text
          |> should
          |> match_equal(
            "s\n"
            <> "  ✗ misses\n"
            <> "    check\n"
            <> "      Step: Then the text is\n"
            <> "            long\n"
            <> "      Message: No recording matches GET /a\n"
            <> "               Nearest recording: a.json\n"
            <> "                 origin:\n"
            <> "\n"
            <> "                 - x\n"
            <> "                 + y\n"
            <> "      Operation: contain\n"
            <> "      Pattern:   x\n"
            <> "                 y\n"
            <> "      Actual:    one\n"
            <> "                 two\n"
            <> "    check\n"
            <> "      Message: plain\n"
            <> "      Description: is even\n"
            <> "                   and small\n"
            <> "      Actual:      7\n"
            <> "                   8\n"
            <> "    Run it alone: gleam test -- --only \"s/misses\"\n"
            <> "\n"
            <> "Summary: 1 run, 1 failed, 0 passed in 0ms\n",
          )
          |> require_match(
            "each line after the first should start under the first",
          )
        },
      ),
      it("colours a message of more than one line as one value", fn() {
        // Arrange
        let report =
          report_of([
            result_of(
              ["s"],
              "misses",
              Failed,
              [AssertionFailure("check", "first\nsecond", None)],
              Unit,
            ),
          ])

        // Act
        let text = render(config(True, BddFailuresOnly), report)

        // Assert
        text
        |> should
        |> match_equal(
          "\u{001B}[1m\u{001B}[36ms\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[31m✗\u{001B}[0m \u{001B}[31mmisses\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mcheck\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Message: \u{001B}[0m\u{001B}[31mfirst\n"
          <> "               second\u{001B}[0m\n"
          <> "    \u{001B}[2mRun it alone: \u{001B}[0mgleam test -- --only \"s/misses\"\n"
          <> "\n"
          <> "\u{001B}[1m\u{001B}[36mSummary: \u{001B}[0m\u{001B}[0m\u{001B}[36m1\u{001B}[0m run, \u{001B}[31m1\u{001B}[0m failed, \u{001B}[32m0\u{001B}[0m passed in \u{001B}[36m0ms\u{001B}[0m\n",
        )
        |> require_match(
          "the margin should sit inside the colour of the message",
        )
      }),
      it("names the step with the place that is known", fn() {
        // Arrange
        let step_failure = fn(file, line) {
          failure(
            "Undefined step: When I pay",
            StepFailure(
              keyword: "When",
              text: "I pay",
              file: file,
              line: line,
              cause: None,
            ),
          )
        }
        let report =
          report_of([
            result_of(
              ["s"],
              "pays",
              Failed,
              [
                step_failure(None, Some(4)),
                step_failure(Some("pay.feature"), None),
                step_failure(None, None),
              ],
              Unit,
            ),
          ])

        // Act
        let text = format(report)

        // Assert
        text
        |> should
        |> match_equal(
          "s\n"
          <> "  ✗ pays\n"
          <> "    check\n"
          <> "      Step: When I pay (line 4)\n"
          <> "      Message: Undefined step: When I pay\n"
          <> "    check\n"
          <> "      Step: When I pay (pay.feature)\n"
          <> "      Message: Undefined step: When I pay\n"
          <> "    check\n"
          <> "      Step: When I pay\n"
          <> "      Message: Undefined step: When I pay\n"
          <> "    Run it alone: gleam test -- --only \"s/pays\"\n"
          <> "\n"
          <> "Summary: 1 run, 1 failed, 0 passed in 0ms\n",
        )
        |> require_match("expected the line, the file, then no place")
      }),
      it("colours the step line and the diff", fn() {
        // Arrange
        let report =
          report_of([
            result_of(
              ["s"],
              "checks",
              Failed,
              [
                failure(
                  "",
                  StepFailure(
                    keyword: "Then",
                    text: "the receipt matches",
                    file: None,
                    line: Some(9),
                    cause: Some(SnapshotFailure(
                      actual: "a\nc",
                      expected: "a\nb",
                      snapshot_path: "r.snap",
                      is_missing: False,
                    )),
                  ),
                ),
              ],
              Unit,
            ),
          ])

        // Act
        let text = render(config(True, BddFailuresOnly), report)

        // Assert
        text
        |> should
        |> match_equal(
          "\u{001B}[1m\u{001B}[36ms\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[31m✗\u{001B}[0m \u{001B}[31mchecks\u{001B}[0m\n"
          <> "    \u{001B}[1m\u{001B}[35mcheck\u{001B}[0m\u{001B}[0m\n"
          <> "  \u{001B}[2m    Step: \u{001B}[0m\u{001B}[36mThen the receipt matches (line 9)\u{001B}[0m\n"
          <> "  \u{001B}[2m    Snapshot: \u{001B}[0m\u{001B}[36mr.snap\u{001B}[0m\n"
          <> "      \u{001B}[2mDiff (- expected, + actual):\u{001B}[0m\n"
          <> "          a\n"
          <> "        \u{001B}[32m- b\u{001B}[0m\n"
          <> "        \u{001B}[31m+ c\u{001B}[0m\n"
          <> "    \u{001B}[2mRun it alone: \u{001B}[0mgleam test -- --only \"s/checks\"\n"
          <> "\n"
          <> "\u{001B}[1m\u{001B}[36mSummary: \u{001B}[0m\u{001B}[0m\u{001B}[36m1\u{001B}[0m run, \u{001B}[31m1\u{001B}[0m failed, \u{001B}[32m0\u{001B}[0m passed in \u{001B}[36m0ms\u{001B}[0m\n",
        )
        |> require_match(
          "expected the step line in cyan and the diff in colour",
        )
      }),
    ]),
  ])
}

fn sample_results() -> List(TestResult) {
  [
    TestResult(
      name: "t1",
      groups: ["suite"],
      status: Passed,
      duration_ms: 1,
      tags: [],
      failures: [],
      kind: Unit,
    ),
    TestResult(
      name: "t2",
      groups: ["suite"],
      status: Failed,
      duration_ms: 1,
      tags: [],
      failures: [
        AssertionFailure(operator: "fail", message: "nope", payload: None),
      ],
      kind: Unit,
    ),
  ]
}

fn result_of(
  groups: List(String),
  name: String,
  status: Status,
  failures: List(AssertionFailure),
  kind: TestKind,
) -> TestResult {
  TestResult(
    name: name,
    groups: groups,
    status: status,
    duration_ms: 0,
    tags: [],
    failures: failures,
    kind: kind,
  )
}

fn failure(message: String, payload: FailurePayload) -> AssertionFailure {
  AssertionFailure(operator: "check", message: message, payload: Some(payload))
}

fn timeout_failure() -> AssertionFailure {
  AssertionFailure(operator: "timeout", message: "too slow", payload: None)
}

/// One test of each status, in one group.
fn every_status() -> List(TestResult) {
  [
    result_of(["s"], "passes", Passed, [], Unit),
    result_of(
      ["s"],
      "fails",
      Failed,
      [failure("bad", EqualityFailure(actual: "1", expected: "2"))],
      Unit,
    ),
    result_of(["s"], "skips", Skipped, [], Unit),
    result_of(["s"], "waits", Pending, [], Unit),
    result_of(["s"], "times out", TimedOut, [timeout_failure()], Unit),
    result_of(
      ["s"],
      "has no setup",
      SetupFailed,
      [
        AssertionFailure(
          operator: "before_each",
          message: "no db",
          payload: None,
        ),
      ],
      Unit,
    ),
  ]
}

/// One failure of each payload, with both values of every Bool.
fn every_payload() -> List(AssertionFailure) {
  [
    failure("", BooleanFailure(actual: True, expected: False)),
    failure("", BooleanFailure(actual: False, expected: True)),
    failure("", OptionFailure(actual: "None", expected_some: True)),
    failure("", OptionFailure(actual: "Some(1)", expected_some: False)),
    failure("", ResultFailure(actual: "Error(1)", expected_ok: True)),
    failure("", ResultFailure(actual: "Ok(1)", expected_ok: False)),
    failure(
      "",
      CollectionFailure(actual: "[1]", expected: "2", operation: "contain"),
    ),
    failure(
      "",
      ComparisonFailure(actual: "1", expected: "2", operator: "greater"),
    ),
    failure(
      "",
      StringMatchFailure(actual: "abc", pattern: "x", operation: "start_with"),
    ),
    failure(
      "",
      SnapshotFailure(
        actual: "new",
        expected: "",
        snapshot_path: "a.snap",
        is_missing: True,
      ),
    ),
    failure(
      "",
      SnapshotFailure(
        actual: "new",
        expected: "old",
        snapshot_path: "b.snap",
        is_missing: False,
      ),
    ),
    failure("", CustomMatcherFailure(actual: "7", description: "is even")),
  ]
}

fn config(color: Bool, mode: BddOutputMode) {
  BddReporterConfig(color: color, mode: mode)
}

fn gherkin_results() -> List(TestResult) {
  [
    result_of(
      ["Cart"],
      "adds",
      Passed,
      [],
      GherkinScenario(scenario_id: "c1", feature: Some("Cart"), rule: None),
    ),
    result_of(
      ["Cart"],
      "removes",
      Failed,
      [failure("gone", EqualityFailure(actual: "1", expected: "0"))],
      GherkinScenario(scenario_id: "c2", feature: Some("Cart"), rule: None),
    ),
  ]
}

fn assert_summary_text(out: String) {
  case out == "" {
    True ->
      Ok(
        AssertionFailed(AssertionFailure(
          operator: "bdd.format_summary_only",
          message: "expected non-empty summary",
          payload: None,
        )),
      )
    False -> Ok(AssertionOk)
  }
}

fn assert_incremental_format(actual_value) {
  case actual_value {
    Ok(r) -> {
      let previous = []
      let _ = format_incremental(r, previous)
      let _ = format_incremental_with_test_indent(r, previous, 2)
      let _ = format_incremental_parts_with_test_indent(r, previous, 2)
      Ok(AssertionOk)
    }
    Error(Nil) ->
      Ok(
        AssertionFailed(AssertionFailure(
          operator: "bdd",
          message: "expected sample_results to have at least one element",
          payload: None,
        )),
      )
  }
}

fn render_sample_results(reporter) {
  case reporter {
    Bdd(config) -> render(config, report_of(sample_results()))
    _ -> ""
  }
}
