import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd
import dream_test/reporters/json.{
  format, format_pretty, pretty, print_pretty, render,
}
import dream_test/reporters/types.{Json, JsonReporterConfig} as _
import dream_test/types.{
  type AssertionFailure, type FailurePayload, type Status, type TestKind,
  type TestResult, AssertionFailure, AssertionOk, BeforeAllHook, BooleanFailure,
  CollectionFailure, ComparisonFailure, CustomMatcherFailure, EqualityFailure,
  Failed, GherkinScenario, OptionFailure, Passed, Pending, ResultFailure,
  SetupFailed, SetupStopped, Skipped, SnapshotFailure, StepFailure,
  StringMatchFailure, TestResult, TimedOut, Unit, run_report,
}
import dream_test/unit.{describe, group, it}
import fixtures/test_results.{report_of, report_with_cleanup_failure}
import gleam/list.{length, map}
import gleam/option.{None, Some}
import gleam/string.{contains, ends_with, join, split, split_once}

pub fn tests() {
  describe("dream_test/reporters/json", [
    it("format emits JSON containing the test name", fn() {
      // Arrange
      let out = format(report_of(sample_results()))

      // Act
      let actual_value = contains(out, "\"t1\"")

      // Assert
      actual_value
      |> should
      |> match_equal(True)
      |> require_match("expected the report to include this field")
    }),

    it("format_pretty emits JSON containing the test name", fn() {
      // Arrange
      let out = format_pretty(report_of(sample_results()))

      // Act
      let actual_value = contains(out, "\"t1\"")

      // Assert
      actual_value
      |> should
      |> match_equal(True)
      |> require_match("expected the report to include this field")
    }),

    it("report and report_pretty do not crash", fn() {
      // Arrange
      let write = fn(_s: String) { Nil }
      json.report(report_of(sample_results()), write)

      // Act
      print_pretty(report_of(sample_results()), write)

      // Assert
      Ok(AssertionOk)
    }),

    group("builders", [
      it("pretty turns on pretty output", fn() {
        // Act
        let actual_value =
          json.new()
          |> pretty()

        // Assert
        actual_value
        |> should
        |> match_equal(Json(JsonReporterConfig(pretty: True)))
        |> require_match("pretty should set pretty to True")
      }),

      it("pretty leaves a BDD reporter as it is", fn() {
        // Act
        let actual_value =
          bdd.new()
          |> pretty()

        // Assert
        actual_value
        |> should
        |> match_equal(bdd.new())
        |> require_match("pretty should change only a JSON reporter")
      }),
    ]),

    group("render", [
      it("writes compact JSON when pretty is off", fn() {
        // Act
        let actual_value =
          render(
            JsonReporterConfig(pretty: False),
            report_of([
              result_of("passes", Passed, [], Unit),
            ]),
          )
          |> after("\"summary\":")

        // Assert
        actual_value
        |> should
        |> match_equal(
          "{\"total\":1,\"passed\":1,\"failed\":0,\"skipped\":0,\"pending\":0,\"timed_out\":0,\"setup_failed\":0,\"teardown_failed\":0,\"setup_stopped\":0},\"tests\":[{\"name\":\"passes\",\"full_name\":[\"s\",\"passes\"],\"only_path\":\"s/passes\",\"run_alone\":\"gleam test -- --only \\\"s/passes\\\"\",\"status\":\"passed\",\"duration_ms\":2,\"tags\":[],\"kind\":\"unit\",\"failures\":[]}],\"hook_failures\":[]}\n",
        )
        |> require_match("compact JSON should have no spaces or new lines")
      }),

      it("writes indented JSON when pretty is on", fn() {
        // Act
        let actual_value =
          render(
            JsonReporterConfig(pretty: True),
            report_of([
              result_of("passes", Passed, [], Unit),
            ]),
          )
          |> after("\"summary\": ")

        // Assert
        actual_value
        |> should
        |> match_equal(
          "{\n"
          <> "    \"total\": 1,\n"
          <> "    \"passed\": 1,\n"
          <> "    \"failed\": 0,\n"
          <> "    \"skipped\": 0,\n"
          <> "    \"pending\": 0,\n"
          <> "    \"timed_out\": 0,\n"
          <> "    \"setup_failed\": 0,\n"
          <> "    \"teardown_failed\": 0,\n"
          <> "    \"setup_stopped\": 0\n"
          <> "  },\n"
          <> "  \"tests\": [\n"
          <> "    {\n"
          <> "      \"name\": \"passes\",\n"
          <> "      \"full_name\": [\n"
          <> "        \"s\",\n"
          <> "        \"passes\"\n"
          <> "      ],\n"
          <> "      \"only_path\": \"s/passes\",\n"
          <> "      \"run_alone\": \"gleam test -- --only \\\"s/passes\\\"\",\n"
          <> "      \"status\": \"passed\",\n"
          <> "      \"duration_ms\": 2,\n"
          <> "      \"tags\": [],\n"
          <> "      \"kind\": \"unit\",\n"
          <> "      \"failures\": []\n"
          <> "    }\n"
          <> "  ],\n"
          <> "  \"hook_failures\": []\n"
          <> "}\n",
        )
        |> require_match("pretty JSON should have one field on each line")
      }),
    ]),

    group("format", [
      it("writes schema version 2.0", fn() {
        // Act
        let actual_value =
          format(report_of([]))
          |> between("\"version\":", ",")

        // Assert
        actual_value
        |> should
        |> match_equal("\"2.0\"")
        |> require_match("the schema version should be 2.0")
      }),

      it("counts the teardown failures in the summary", fn() {
        // Act
        let actual_value =
          format(report_with_cleanup_failure([]))
          |> between("\"summary\":", ",\"tests\"")

        // Assert
        actual_value
        |> should
        |> match_equal(
          "{\"total\":0,\"passed\":0,\"failed\":0,\"skipped\":0,\"pending\":0,\"timed_out\":0,\"setup_failed\":0,\"teardown_failed\":1,\"setup_stopped\":0}",
        )
        |> require_match("the summary should count the teardown failures")
      }),

      it("counts stopped setups apart from failed teardown hooks", fn() {
        // Act
        let actual_value =
          run_report(
            tests: [],
            hook_failures: [
              SetupStopped(
                setup: BeforeAllHook,
                path: ["root"],
                reason: "Boom",
                not_run: [],
              ),
            ],
            reporter_crashes: [],
          )
          |> format
          |> between("\"summary\":", ",\"tests\"")

        // Assert
        actual_value
        |> should
        |> match_equal(
          "{\"total\":0,\"passed\":0,\"failed\":0,\"skipped\":0,\"pending\":0,\"timed_out\":0,\"setup_failed\":0,\"teardown_failed\":0,\"setup_stopped\":1}",
        )
        |> require_match("a stopped setup should have its own count")
      }),

      it("writes every hook failure after the tests", fn() {
        // Act
        let actual_value =
          format(report_with_cleanup_failure([]))
          |> after("\"tests\":")

        // Assert
        actual_value
        |> should
        |> match_equal(
          "[],\"hook_failures\":[{\"kind\":\"teardown_failed\",\"hook\":\"after_all\",\"path\":[\"root\"],\"message\":\"no cleanup\"}]}\n",
        )
        |> require_match(
          "each hook failure should have its kind, hook, path and message",
        )
      }),

      it("writes a stopped setup with its setup hook and reason", fn() {
        // Act
        let actual_value =
          run_report(
            tests: [],
            hook_failures: [
              SetupStopped(
                setup: BeforeAllHook,
                path: ["root"],
                reason: "Boom",
                not_run: [["root", "b"], ["root", "c"]],
              ),
            ],
            reporter_crashes: [],
          )
          |> format
          |> after("\"tests\":")

        // Assert
        actual_value
        |> should
        |> match_equal(
          "[],\"hook_failures\":[{\"kind\":\"setup_stopped\",\"hook\":\"before_all\",\"path\":[\"root\"],\"message\":\"Boom\",\"not_run\":[[\"root\",\"b\"],[\"root\",\"c\"]]}]}\n",
        )
        |> require_match("a stopped setup should have its own kind")
      }),

      it("counts every status in the summary", fn() {
        // Act
        let actual_value =
          format(report_of(every_status()))
          |> between("\"summary\":", ",\"tests\"")

        // Assert
        actual_value
        |> should
        |> match_equal(
          "{\"total\":6,\"passed\":1,\"failed\":1,\"skipped\":1,\"pending\":1,\"timed_out\":1,\"setup_failed\":1,\"teardown_failed\":0,\"setup_stopped\":0}",
        )
        |> require_match("the summary should count each status")
      }),

      it("writes the Feature and the Rule of a Gherkin scenario", fn() {
        // Act
        let actual_value =
          format(
            report_of([
              result_of(
                "sells",
                Passed,
                [],
                GherkinScenario(
                  scenario_id: "F::Rule: Stock::sells#1",
                  feature: Some("F"),
                  rule: Some("Rule: Stock"),
                ),
              ),
            ]),
          )
          |> after("\"tests\":")

        // Assert
        actual_value
        |> should
        |> match_equal(
          "[{\"name\":\"sells\",\"full_name\":[\"s\",\"sells\"],\"only_path\":\"s/sells\",\"run_alone\":\"gleam test -- --only \\\"s/sells\\\"\",\"status\":\"passed\",\"duration_ms\":2,\"tags\":[],\"kind\":\"gherkin:F::Rule: Stock::sells#1\",\"feature\":\"F\",\"rule\":\"Rule: Stock\",\"failures\":[]}],\"hook_failures\":[]}\n",
        )
        |> require_match(
          "a Gherkin scenario should have its Feature and its Rule",
        )
      }),

      it("writes a null Feature for a scenario outside a Feature", fn() {
        // Act
        let actual_value =
          format(
            report_of([
              result_of(
                "pays",
                Passed,
                [],
                GherkinScenario(
                  scenario_id: "pays#1",
                  feature: None,
                  rule: None,
                ),
              ),
            ]),
          )
          |> after("\"tests\":")

        // Assert
        actual_value
        |> should
        |> match_equal(
          "[{\"name\":\"pays\",\"full_name\":[\"s\",\"pays\"],\"only_path\":\"s/pays\",\"run_alone\":\"gleam test -- --only \\\"s/pays\\\"\",\"status\":\"passed\",\"duration_ms\":2,\"tags\":[],\"kind\":\"gherkin:pays#1\",\"feature\":null,\"rule\":null,\"failures\":[]}],\"hook_failures\":[]}\n",
        )
        |> require_match(
          "a scenario outside a Feature should have a null Feature",
        )
      }),

      it("writes the status and kind of every test", fn() {
        // Act
        let actual_value =
          format(report_of(every_status()))
          |> after("\"tests\":")

        // Assert
        actual_value
        |> should
        |> match_equal(
          "[{\"name\":\"passes\",\"full_name\":[\"s\",\"passes\"],\"only_path\":\"s/passes\",\"run_alone\":\"gleam test -- --only \\\"s/passes\\\"\",\"status\":\"passed\",\"duration_ms\":2,\"tags\":[],\"kind\":\"unit\",\"failures\":[]},{\"name\":\"fails\",\"full_name\":[\"s\",\"fails\"],\"only_path\":\"s/fails\",\"run_alone\":\"gleam test -- --only \\\"s/fails\\\"\",\"status\":\"failed\",\"duration_ms\":2,\"tags\":[],\"kind\":\"unit\",\"failures\":[{\"operator\":\"check\",\"message\":\"m\"}]},{\"name\":\"skips\",\"full_name\":[\"s\",\"skips\"],\"only_path\":\"s/skips\",\"run_alone\":\"gleam test -- --only \\\"s/skips\\\"\",\"status\":\"skipped\",\"duration_ms\":2,\"tags\":[],\"kind\":\"gherkin:f:1\",\"feature\":null,\"rule\":null,\"failures\":[]},{\"name\":\"waits\",\"full_name\":[\"s\",\"waits\"],\"only_path\":\"s/waits\",\"run_alone\":\"gleam test -- --only \\\"s/waits\\\"\",\"status\":\"pending\",\"duration_ms\":2,\"tags\":[],\"kind\":\"unit\",\"failures\":[]},{\"name\":\"times out\",\"full_name\":[\"s\",\"times out\"],\"only_path\":\"s/times out\",\"run_alone\":\"gleam test -- --only \\\"s/times out\\\"\",\"status\":\"timed_out\",\"duration_ms\":2,\"tags\":[],\"kind\":\"unit\",\"failures\":[]},{\"name\":\"has no setup\",\"full_name\":[\"s\",\"has no setup\"],\"only_path\":\"s/has no setup\",\"run_alone\":\"gleam test -- --only \\\"s/has no setup\\\"\",\"status\":\"setup_failed\",\"duration_ms\":2,\"tags\":[],\"kind\":\"unit\",\"failures\":[]}],\"hook_failures\":[]}\n",
        )
        |> require_match("each test should have its status and kind")
      }),

      it("writes the fields of every failure payload", fn() {
        // Act
        let actual_value =
          format(
            report_of([
              result_of("payloads", Failed, every_payload(), Unit),
            ]),
          )
          |> after("\"failures\":")

        // Assert
        actual_value
        |> should
        |> match_equal(
          "[{\"operator\":\"check\",\"message\":\"m\",\"expected\":\"2\",\"actual\":\"1\"},{\"operator\":\"check\",\"message\":\"m\",\"expected\":false,\"actual\":true},{\"operator\":\"check\",\"message\":\"m\",\"expected_some\":true,\"actual\":\"None\"},{\"operator\":\"check\",\"message\":\"m\",\"expected_ok\":false,\"actual\":\"Ok(1)\"},{\"operator\":\"check\",\"message\":\"m\",\"expected\":\"2\",\"actual\":\"[1]\",\"operation\":\"contain\"},{\"operator\":\"check\",\"message\":\"m\",\"expected\":\"2\",\"actual\":\"1\",\"comparison_operator\":\">\"},{\"operator\":\"check\",\"message\":\"m\",\"pattern\":\"x\",\"actual\":\"abc\",\"operation\":\"start_with\"},{\"operator\":\"check\",\"message\":\"m\",\"expected\":\"old\",\"actual\":\"new\",\"snapshot_path\":\"a.snap\",\"is_missing\":false},{\"operator\":\"check\",\"message\":\"m\",\"actual\":\"7\",\"description\":\"is even\"}]}],\"hook_failures\":[]}\n",
        )
        |> require_match("each payload should have its own fields")
      }),

      it(
        "writes the step of a step failure, then the fields of its cause",
        fn() {
          // Arrange
          let report =
            report_of([
              result_of(
                "steps",
                Failed,
                [
                  failure(StepFailure(
                    keyword: "Then",
                    text: "the total is 2",
                    file: Some("cart.feature"),
                    line: Some(3),
                    cause: Some(EqualityFailure(actual: "1", expected: "2")),
                  )),
                  failure(StepFailure(
                    keyword: "When",
                    text: "I pay",
                    file: None,
                    line: None,
                    cause: None,
                  )),
                ],
                Unit,
              ),
            ])

          // Act
          let text = format(report)

          // Assert
          text
          |> after("\"failures\":")
          |> should
          |> match_equal(
            "[{\"operator\":\"check\",\"message\":\"m\",\"step\":{\"keyword\":\"Then\",\"text\":\"the total is 2\",\"file\":\"cart.feature\",\"line\":3},\"expected\":\"2\",\"actual\":\"1\"},{\"operator\":\"check\",\"message\":\"m\",\"step\":{\"keyword\":\"When\",\"text\":\"I pay\",\"file\":null,\"line\":null}}]}],\"hook_failures\":[]}\n",
          )
          |> require_match("expected the step object before the cause fields")
        },
      ),

      it("keeps escaped characters in pretty output", fn() {
        // Act
        let actual_value =
          format_pretty(
            report_of([
              result_of("say \"hi\"\n{a, b}: [c]", Passed, [], Unit),
            ]),
          )
          |> between("\"name\": ", ",\n")

        // Assert
        actual_value
        |> should
        |> match_equal("\"say \\\"hi\\\"\\n{a, b}: [c]\"")
        |> require_match("characters in a string should not change the layout")
      }),

      it(
        "keeps a string that starts with a combining mark in pretty output",
        fn() {
          // Act
          let actual_value =
            format_pretty(
              report_of([
                result_of("\u{0301}a, b", Passed, [], Unit),
              ]),
            )
            |> between("\"name\": ", ",\n")

          // Assert
          actual_value
          |> should
          |> match_equal("\"\u{0301}a, b\"")
          |> require_match("a combining mark should not join the quote")
        },
      ),

      it(
        "writes unknown as the gleam_stdlib version without the gleam_stdlib application",
        fn() {
          // Act
          let observed_value =
            without_gleam_stdlib_application(fn() { format(report_of([])) })
            |> between("\"gleam_stdlib_version\":", "}")
          // Assert
          observed_value
          |> should
          |> match_equal("\"unknown\"")
          |> require_match("the gleam_stdlib version should be unknown")
        },
      ),

      it("names the system fields for what they report", fn() {
        // Act
        let actual_value =
          format(report_of([]))
          |> between("\"system\":{", "}")
          |> remove_values

        // Assert
        actual_value
        |> should
        |> match_equal("\"os\",\"otp_version\",\"gleam_stdlib_version\"")
        |> require_match("expected os, otp_version and gleam_stdlib_version")
      }),

      it("ends the compact report with a newline", fn() {
        // Act
        let observed_value =
          format(report_of([]))
          |> ends_with("}\n")
        // Assert
        observed_value
        |> should
        |> match_equal(True)
        |> require_match("the compact report should end with a newline")
      }),

      it("ends the pretty report with a newline", fn() {
        // Act
        let observed_value =
          format_pretty(report_of([]))
          |> ends_with("\n}\n")
        // Assert
        observed_value
        |> should
        |> match_equal(True)
        |> require_match("the pretty report should end with a newline")
      }),

      it("has one newline only, at the end of the compact report", fn() {
        // Act
        let actual_value =
          format(report_of(sample_results()))
          |> split("\n")
          |> length

        // Assert
        actual_value
        |> should
        |> match_equal(2)
        |> require_match("the compact report should be one line")
      }),
    ]),
  ])
}

@external(erlang, "dream_test_reporter_test_ffi", "without_gleam_stdlib_application")
fn without_gleam_stdlib_application(function: fn() -> a) -> a

fn result_of(
  name: String,
  status: Status,
  failures: List(AssertionFailure),
  kind: TestKind,
) -> TestResult {
  TestResult(
    name: name,
    groups: ["s"],
    status: status,
    duration_ms: 2,
    tags: [],
    failures: failures,
    kind: kind,
  )
}

fn failure(payload: FailurePayload) -> AssertionFailure {
  AssertionFailure(operator: "check", message: "m", payload: Some(payload))
}

/// One test of each status and kind.
fn every_status() -> List(TestResult) {
  [
    result_of("passes", Passed, [], Unit),
    result_of(
      "fails",
      Failed,
      [AssertionFailure(operator: "check", message: "m", payload: None)],
      Unit,
    ),
    result_of(
      "skips",
      Skipped,
      [],
      GherkinScenario(scenario_id: "f:1", feature: None, rule: None),
    ),
    result_of("waits", Pending, [], Unit),
    result_of("times out", TimedOut, [], Unit),
    result_of("has no setup", SetupFailed, [], Unit),
  ]
}

/// One failure of each payload.
fn every_payload() -> List(AssertionFailure) {
  [
    failure(EqualityFailure(actual: "1", expected: "2")),
    failure(BooleanFailure(actual: True, expected: False)),
    failure(OptionFailure(actual: "None", expected_some: True)),
    failure(ResultFailure(actual: "Ok(1)", expected_ok: False)),
    failure(CollectionFailure(
      actual: "[1]",
      expected: "2",
      operation: "contain",
    )),
    failure(ComparisonFailure(actual: "1", expected: "2", operator: ">")),
    failure(StringMatchFailure(
      actual: "abc",
      pattern: "x",
      operation: "start_with",
    )),
    failure(SnapshotFailure(
      actual: "new",
      expected: "old",
      snapshot_path: "a.snap",
      is_missing: False,
    )),
    failure(CustomMatcherFailure(actual: "7", description: "is even")),
  ]
}

/// The text after a marker. The report starts with a timestamp and the
/// system data, so the tests compare only the fixed part after them.
fn after(text: String, marker: String) -> String {
  case split_once(text, marker) {
    Ok(#(_before, rest)) -> rest
    Error(Nil) -> ""
  }
}

/// The text between two markers.
fn between(text: String, start: String, end: String) -> String {
  case split_once(after(text, start), end) {
    Ok(#(inside, _rest)) -> inside
    Error(Nil) -> ""
  }
}

fn sample_results() -> List(TestResult) {
  [
    TestResult(
      name: "t1",
      groups: ["suite"],
      status: Passed,
      duration_ms: 1,
      tags: ["tag"],
      failures: [],
      kind: Unit,
    ),
  ]
}

/// The field names of a flat JSON object body, without their values.
fn remove_values(object_body: String) -> String {
  object_body
  |> split(",")
  |> map(field_name)
  |> join(",")
}

fn field_name(field: String) -> String {
  case split_once(field, ":") {
    Ok(#(name, _value)) -> name
    Error(Nil) -> field
  }
}
