import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/gherkin.{
  format, format_scenarios, is_gherkin_result, report,
}
import dream_test/types.{
  type AssertionFailure, type FailurePayload, type Status, type TestResult,
  AssertionFailed, AssertionFailure, AssertionOk, BooleanFailure,
  EqualityFailure, Failed, GherkinScenario, Passed, Pending, SetupFailed,
  Skipped, SnapshotFailure, StepFailure, TestResult, TimedOut, Unit,
}
import dream_test/unit.{describe, group, it}
import fixtures/test_results.{report_of, report_with_cleanup_failure}
import gleam/list.{append, last}
import gleam/option.{type Option, None, Some, from_result}

pub fn tests() {
  describe("dream_test/reporters/gherkin", [
    it("format_scenarios prints a Rule heading under its Feature", fn() {
      // Act
      let actual_value =
        format_scenarios([
          scenario(["Suite", "F"], "Outside", Passed, []),
          scenario_in_rule(["Suite", "F"], "Rule: A", "One"),
          scenario_in_rule(["Suite", "F"], "Rule: A", "Two"),
          scenario_in_rule(["Suite", "F"], "Rule: B", "Three"),
          scenario_in_rule(["G"], "Rule: C", "Four"),
          scenario_in_rule([], "Rule: D", "Five"),
        ])

      // Assert
      actual_value
      |> should
      |> match_equal(
        "Feature: F
  Scenario: Outside ✓
  Rule: A
    Scenario: One ✓
    Scenario: Two ✓
  Rule: B
    Scenario: Three ✓
Feature: G
  Rule: C
    Scenario: Four ✓
Rule: D
  Scenario: Five ✓
",
      )
      |> require_match("expected Feature and Rule headings")
    }),

    it("format_scenarios prints a Feature named like a Rule as a Feature", fn() {
      // Act
      let actual_value =
        format_scenarios([
          scenario(["Rule: refunds"], "Paying back", Passed, []),
        ])

      // Assert
      actual_value
      |> should
      |> match_equal("Feature: Rule: refunds\n  Scenario: Paying back ✓\n")
      |> require_match("a scenario outside a Rule has no Rule heading")
    }),

    it("is_gherkin_result is false for non-gherkin kinds", fn() {
      // Arrange
      let result =
        TestResult(
          name: "t",
          groups: ["suite"],
          status: Passed,
          duration_ms: 1,
          tags: [],
          failures: [],
          kind: Unit,
        )

      // Act
      let actual_value = is_gherkin_result(result)

      // Assert
      actual_value
      |> should
      |> match_equal(False)
      |> require_match("a unit test is not a Gherkin scenario")
    }),

    it("format emits some text for a list (even if empty)", fn() {
      // Act
      let out = format(report_of([]))

      // Assert
      case out == "" {
        True ->
          Ok(
            AssertionFailed(AssertionFailure(
              operator: "gherkin.format",
              message: "expected non-empty output",
              payload: None,
            )),
          )
        False -> Ok(AssertionOk)
      }
    }),

    it("report does not crash", fn() {
      // Arrange
      let write = fn(_s: String) { Nil }

      // Act
      report(report_of([]), write)

      // Assert
      Ok(AssertionOk)
    }),

    it("is_gherkin_result is true for a Gherkin scenario", fn() {
      // Act
      let actual_value = is_gherkin_result(scenario(["F"], "s", Passed, []))

      // Assert
      actual_value
      |> should
      |> match_equal(True)
      |> require_match("a GherkinScenario result is a Gherkin result")
    }),

    group("format", [
      it("writes the hook failures before the summary", fn() {
        // Act
        let actual_value =
          format(
            report_with_cleanup_failure([
              scenario(["Cart"], "adds", Passed, []),
            ]),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Feature: Cart\n"
          <> "  Scenario: adds ✓\n"
          <> "\n"
          <> "Setup and teardown failures:\n"
          <> "  after_all in root\n"
          <> "    no cleanup\n"
          <> "\n"
          <> "Summary: 1 run, 0 failed, 1 passed, 1 teardown failed in 0ms\n",
        )
        |> require_match("the hook failures should have their own section")
      }),

      it("writes every status and the failures", fn() {
        // Act
        let actual_value = format(report_of(every_status()))

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Feature: Cart\n"
          <> "  Scenario: adds ✓\n"
          <> "  Scenario: removes ✗\n"
          <> "      ✗ check\n"
          <> "        Message: bad\n"
          <> "        Expected: 2\n"
          <> "        Actual:   1\n"
          <> "      ✗ check\n"
          <> "      ✗ check\n"
          <> "      Run it alone: gleam test -- --only \"Cart/removes\"\n"
          <> "  Scenario: empties -\n"
          <> "Feature: Checkout\n"
          <> "  Scenario: pays ~\n"
          <> "  Scenario: waits !\n"
          <> "      ✗ check\n"
          <> "        Message: too slow\n"
          <> "      Run it alone: gleam test -- --only \"Checkout/waits\"\n"
          <> "  Scenario: ships ⚠\n"
          <> "      ✗ check\n"
          <> "        Message: no db\n"
          <> "      Run it alone: gleam test -- --only \"Checkout/ships\"\n"
          <> "\n"
          <> "Summary: 6 run, 1 failed, 1 passed, 1 skipped, 1 pending, 1 timed out, 1 setup failed in 0ms\n",
        )
        |> require_match("each status should have its marker")
      }),

      it("writes no heading for a scenario with no Feature and no group", fn() {
        // Act
        let actual_value =
          format(report_of([scenario([], "alone", Passed, [])]))

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Scenario: alone ✓\n"
          <> "\n"
          <> "Summary: 1 run, 0 failed, 1 passed in 0ms\n",
        )
        |> require_match(
          "a scenario with nothing to name should have no heading",
        )
      }),

      it("writes the groups of a scenario in no Feature as its heading", fn() {
        // Act
        let actual_value =
          format_scenarios([
            scenario_without_feature(["Shop", "Billing"], "pays"),
          ])

        // Assert
        actual_value
        |> should
        |> match_equal("Shop > Billing\n  Scenario: pays ✓\n")
        |> require_match("the groups should be the heading, with no Feature")
      }),

      it("writes the groups of a unit test as its heading", fn() {
        // Act
        let actual_value =
          format_scenarios([
            TestResult(
              ..scenario(["math", "add"], "sums", Passed, []),
              kind: Unit,
            ),
          ])

        // Assert
        actual_value
        |> should
        |> match_equal("math > add\n  Scenario: sums ✓\n")
        |> require_match("a unit test has no Feature")
      }),

      it("format_scenarios writes the scenarios without a summary", fn() {
        // Act
        let actual_value =
          format_scenarios([
            scenario(["Cart"], "adds", Passed, []),
            scenario(["Cart"], "removes", Failed, [failure("bad", None)]),
          ])

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Feature: Cart\n"
          <> "  Scenario: adds ✓\n"
          <> "  Scenario: removes ✗\n"
          <> "      ✗ check\n"
          <> "        Message: bad\n"
          <> "      Run it alone: gleam test -- --only \"Cart/removes\"\n",
        )
        |> require_match("format_scenarios should give no summary line")
      }),

      it("puts each line of a message or step under its first line", fn() {
        // Act
        let actual_value =
          format_scenarios([
            scenario(["Cart"], "misses", Failed, [
              failure(
                "No recording matches GET /a\nNearest recording: a.json\n  origin:\n\n  - x\r\n  + y",
                Some(StepFailure(
                  keyword: "Then",
                  text: "the text is\nlong",
                  file: None,
                  line: None,
                  cause: None,
                )),
              ),
            ]),
          ])

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Feature: Cart\n"
          <> "  Scenario: misses ✗\n"
          <> "      ✗ check\n"
          <> "        Step: Then the text is\n"
          <> "              long\n"
          <> "        Message: No recording matches GET /a\n"
          <> "                 Nearest recording: a.json\n"
          <> "                   origin:\n"
          <> "\n"
          <> "                   - x\n"
          <> "                   + y\n"
          <> "      Run it alone: gleam test -- --only \"Cart/misses\"\n",
        )
        |> require_match(
          "each line after the first should start under the first",
        )
      }),

      it("format_scenarios gives no text for no results", fn() {
        // Act
        let actual_value = format_scenarios([])

        // Assert
        actual_value
        |> should
        |> match_equal("")
        |> require_match("no results should give no text")
      }),

      it("shows the duration of a slow scenario", fn() {
        // Act
        let actual_value =
          format(
            report_of([
              TestResult(
                ..scenario(["F"], "slow", Passed, []),
                duration_ms: 1500,
              ),
            ]),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Feature: F\n"
          <> "  Scenario: slow ✓ (1.5s)\n"
          <> "\n"
          <> "Summary: 1 run, 0 failed, 1 passed in 1.5s\n",
        )
        |> require_match("a slow scenario should show its duration")
      }),
    ]),
    group("step failures", [
      it("names the step, its file and its line before the message", fn() {
        // Arrange
        let failed =
          AssertionFailure(
            operator: "be_equal",
            message: "the total should match",
            payload: Some(StepFailure(
              keyword: "Then",
              text: "the total is 15.00",
              file: Some("test/cart.feature"),
              line: Some(7),
              cause: Some(EqualityFailure(actual: "14.0", expected: "15.0")),
            )),
          )

        // Act
        let text =
          format_scenarios([
            scenario(["Cart"], "totals", Failed, [failed]),
          ])

        // Assert
        text
        |> should
        |> match_equal(
          "Feature: Cart\n"
          <> "  Scenario: totals ✗\n"
          <> "      ✗ be_equal\n"
          <> "        Step: Then the total is 15.00 (test/cart.feature:7)\n"
          <> "        Message: the total should match\n"
          <> "        Expected: 15.0\n"
          <> "        Actual:   14.0\n"
          <> "      Run it alone: gleam test -- --only \"Cart/totals\"\n",
        )
        |> require_match("expected the step line first")
      }),
      it("names the step with the place that is known", fn() {
        // Arrange
        let step_failure = fn(file, line) {
          AssertionFailure(
            operator: "step",
            message: "Undefined step: When I pay",
            payload: Some(StepFailure(
              keyword: "When",
              text: "I pay",
              file: file,
              line: line,
              cause: None,
            )),
          )
        }

        // Act
        let text =
          format_scenarios([
            scenario(["Cart"], "pays", Failed, [
              step_failure(None, Some(4)),
              step_failure(Some("pay.feature"), None),
              step_failure(None, None),
            ]),
          ])

        // Assert
        text
        |> should
        |> match_equal(
          "Feature: Cart\n"
          <> "  Scenario: pays ✗\n"
          <> "      ✗ step\n"
          <> "        Step: When I pay (line 4)\n"
          <> "        Message: Undefined step: When I pay\n"
          <> "      ✗ step\n"
          <> "        Step: When I pay (pay.feature)\n"
          <> "        Message: Undefined step: When I pay\n"
          <> "      ✗ step\n"
          <> "        Step: When I pay\n"
          <> "        Message: Undefined step: When I pay\n"
          <> "      Run it alone: gleam test -- --only \"Cart/pays\"\n",
        )
        |> require_match("expected the line, the file, then no place")
      }),
      it("shows a snapshot of more than one line as a diff", fn() {
        // Arrange
        let failed =
          failure(
            "the receipt should match",
            Some(SnapshotFailure(
              actual: "a\nB",
              expected: "a\nb",
              snapshot_path: "r.snap",
              is_missing: False,
            )),
          )

        // Act
        let text =
          format_scenarios([
            scenario(["Cart"], "prints", Failed, [failed]),
          ])

        // Assert
        text
        |> should
        |> match_equal(
          "Feature: Cart\n"
          <> "  Scenario: prints ✗\n"
          <> "      ✗ check\n"
          <> "        Message: the receipt should match\n"
          <> "        Snapshot: r.snap\n"
          <> "        Diff (- expected, + actual):\n"
          <> "            a\n"
          <> "          - b\n"
          <> "          + B\n"
          <> "      Run it alone: gleam test -- --only \"Cart/prints\"\n",
        )
        |> require_match("expected the diff under the snapshot path")
      }),
      it("names a missing snapshot", fn() {
        // Arrange
        let failed =
          failure(
            "",
            Some(SnapshotFailure(
              actual: "",
              expected: "",
              snapshot_path: "r.snap",
              is_missing: True,
            )),
          )

        // Act
        let text =
          format_scenarios([
            scenario(["Cart"], "prints", Failed, [failed]),
          ])

        // Assert
        text
        |> should
        |> match_equal(
          "Feature: Cart\n"
          <> "  Scenario: prints ✗\n"
          <> "      ✗ check\n"
          <> "        Snapshot missing: r.snap\n"
          <> "      Run it alone: gleam test -- --only \"Cart/prints\"\n",
        )
        |> require_match("expected the path of the missing snapshot")
      }),
      it("shows an equality failure of more than one line as a diff", fn() {
        // Arrange
        let failed =
          failure("", Some(EqualityFailure(actual: "x\nz", expected: "x\ny")))

        // Act
        let text =
          format_scenarios([
            scenario(["Cart"], "compares", Failed, [failed]),
          ])

        // Assert
        text
        |> should
        |> match_equal(
          "Feature: Cart\n"
          <> "  Scenario: compares ✗\n"
          <> "      ✗ check\n"
          <> "        Diff (- expected, + actual):\n"
          <> "            x\n"
          <> "          - y\n"
          <> "          + z\n"
          <> "      Run it alone: gleam test -- --only \"Cart/compares\"\n",
        )
        |> require_match("expected the diff in place of Expected and Actual")
      }),
    ]),
  ])
}

fn scenario(
  groups: List(String),
  name: String,
  status: Status,
  failures: List(AssertionFailure),
) -> TestResult {
  TestResult(
    name: name,
    groups: groups,
    status: status,
    duration_ms: 0,
    tags: [],
    failures: failures,
    kind: GherkinScenario(
      scenario_id: "id",
      feature: from_result(last(groups)),
      rule: None,
    ),
  )
}

/// A passed scenario under the groups `groups` that is in no Feature.
fn scenario_without_feature(groups: List(String), name: String) -> TestResult {
  TestResult(
    ..scenario(groups, name, Passed, []),
    kind: GherkinScenario(scenario_id: "id", feature: None, rule: None),
  )
}

/// A passed scenario inside the Rule `rule`, under the groups `groups`.
fn scenario_in_rule(
  groups: List(String),
  rule: String,
  name: String,
) -> TestResult {
  TestResult(
    ..scenario(append(groups, [rule]), name, Passed, []),
    kind: GherkinScenario(
      scenario_id: "id",
      feature: from_result(last(groups)),
      rule: Some(rule),
    ),
  )
}

fn failure(
  message: String,
  payload: Option(FailurePayload),
) -> AssertionFailure {
  AssertionFailure(operator: "check", message: message, payload: payload)
}

/// Two features, one scenario of each status.
fn every_status() -> List(TestResult) {
  [
    scenario(["Cart"], "adds", Passed, []),
    scenario(["Cart"], "removes", Failed, [
      failure("bad", Some(EqualityFailure(actual: "1", expected: "2"))),
      failure("", Some(BooleanFailure(actual: True, expected: False))),
      failure("", None),
    ]),
    scenario(["Cart"], "empties", Skipped, []),
    scenario(["Checkout"], "pays", Pending, []),
    scenario(["Checkout"], "waits", TimedOut, [
      failure("too slow", None),
    ]),
    scenario(["Checkout"], "ships", SetupFailed, [
      failure("no db", None),
    ]),
  ]
}
