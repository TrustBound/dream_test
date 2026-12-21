//// Tests of `--only`: the paths on the command line, the tests that they
//// select, the error of a wrong path, and the `Run it alone` line of the
//// reporters.

import dream_test/child_timeout.{with_child_timeout}
import dream_test/file.{error_to_string, read}
import dream_test/matchers.{match_equal, match_substring, require_match, should}
import dream_test/reporters/bdd.{render}
import dream_test/reporters/gherkin
import dream_test/reporters/json
import dream_test/reporters/types.{
  type BddReporterConfig, BddFull, BddReporterConfig,
} as _
import dream_test/runner.{
  type RunBuilder, type TestInfo, new, run, set_arguments, set_test_filter,
  silent,
}
import dream_test/selection.{
  OnlyPath, format_command, format_path, format_selection_error,
  format_shell_argument, parse_arguments, validate_paths,
  validate_selected_paths,
}
import dream_test/types.{
  type AssertionFailure, type TestKind, type TestResult, AssertionFailure,
  AssertionOk, Failed, GherkinScenario, StepFailure, TestResult, Unit,
  get_full_name, get_tests,
}
import dream_test/unit.{
  after_all, after_each, before_all, before_each, describe, group, it, with_tags,
}
import fixtures/test_results.{report_of}
import gleam/erlang/process.{type Subject, new_subject, receive, send}
import gleam/list.{contains, map, reverse}
import gleam/option.{None, Some}
import gleam/result

const bergen_failure_text =
  "Forecast
  ✗ gives the forecast for Bergen
    be_ok
      Message: Bergen should have a forecast
    Run it alone: gleam test -- --only \"Forecast/gives the forecast for Bergen\"
"

const cart_failure_text =
  "Feature: Shopping cart
  ✗ Scenario: adds an item
    step
      Step: Then the cart has 2 items (line 7)
      Message: expected 2 items
    Run it alone: gleam test -- --only \"Shopping cart/adds an item\"
"

pub fn tests() {
  describe("--only", [
    group("the command line", [
      it("has no path when it has no --only", fn() {
        // Act
        let actual_value = parse_arguments([])

        // Assert
        actual_value
        |> should
        |> match_equal(Ok([]))
        |> require_match("no argument should select every test")
      }),
      it("reads one path", fn() {
        // Act
        let actual_value = parse_arguments(["--only", bergen])

        // Assert
        actual_value
        |> should
        |> match_equal(
          Ok([
            OnlyPath(text: bergen, names: [
              "Forecast",
              "gives the forecast for Bergen",
            ]),
          ]),
        )
        |> require_match("one --only should give one path")
      }),
      it("reads each --only, and ignores other arguments", fn() {
        // Act
        let actual_value =
          parse_arguments([
            "--verbose",
            "--only",
            "Forecast",
            "--only",
            "Tasks/adds a task",
          ])

        // Assert
        actual_value
        |> should
        |> match_equal(
          Ok([
            OnlyPath(text: "Forecast", names: ["Forecast"]),
            OnlyPath(text: "Tasks/adds a task", names: ["Tasks", "adds a task"]),
          ]),
        )
        |> require_match("each --only should give a path, in order")
      }),
      it("reads \\/ as a / and \\\\ as a \\ in a name", fn() {
        // Act
        let actual_value =
          parse_arguments(["--only", "Math/1 \\/ 2 is a half/a\\\\b"])

        // Assert
        actual_value
        |> should
        |> match_equal(
          Ok([
            OnlyPath(text: "Math/1 \\/ 2 is a half/a\\\\b", names: [
              "Math",
              "1 / 2 is a half",
              "a\\b",
            ]),
          ]),
        )
        |> require_match("the escapes should be part of the names")
      }),
      it("gives an error for an empty path", fn() {
        // Act
        let actual_value = parse_arguments(["--only", ""])

        // Assert
        actual_value
        |> result.map_error(format_selection_error)
        |> should
        |> match_equal(Error(
          "\n--only needs a path\n"
          <> "  The path after --only is empty.\n"
          <> "  Fix: put the path of a test, a group or a suite after --only, for example: gleam test -- --only \"Suite/group/test\"\n\n",
        ))
        |> require_match("an empty path should be an error")
      }),
      it("gives an error for --only at the end", fn() {
        // Act
        let actual_value = parse_arguments(["--only"])

        // Assert
        actual_value
        |> result.map_error(format_selection_error)
        |> should
        |> match_equal(Error(
          "\n--only needs a path\n"
          <> "  The command line ends after --only.\n"
          <> "  Fix: put the path of a test, a group or a suite after --only, for example: gleam test -- --only \"Suite/group/test\"\n\n",
        ))
        |> require_match("--only with no path should be an error")
      }),
      it("gives an error for a \\ before another character", fn() {
        // Act
        let actual_value = parse_arguments(["--only", "Math/a\\b"])

        // Assert
        actual_value
        |> result.map_error(format_selection_error)
        |> should
        |> match_equal(Error(
          "\n--only path is not correct: 'Math/a\\b'\n"
          <> "  Reason: a \\ in a path must come before a / or a \\.\n"
          <> "  Fix: write a / in a name as \\/, and a \\ in a name as \\\\.\n\n",
        ))
        |> require_match("an unknown escape should be an error")
      }),
    ]),
    group("the printed command", [
      it("escapes \\ and / in each name", fn() {
        // Act
        let actual_value = format_path(["Math", "1 / 2", "a\\b"])

        // Assert
        actual_value
        |> should
        |> match_equal("Math/1 \\/ 2/a\\\\b")
        |> require_match("the path should escape the names")
      }),
      it("puts a plain path in double quotes", fn() {
        // Act
        let actual_value =
          format_command(["Forecast", "gives the forecast for Bergen"])

        // Assert
        actual_value
        |> should
        |> match_equal(
          "gleam test -- --only \"Forecast/gives the forecast for Bergen\"",
        )
        |> require_match("a plain path should be in double quotes")
      }),
      it("keeps a ' in double quotes", fn() {
        // Act
        let actual_value = format_shell_argument("Cart/it's empty")

        // Assert
        actual_value
        |> should
        |> match_equal("\"Cart/it's empty\"")
        |> require_match("a ' is safe in double quotes")
      }),
      it("puts a path with \" $ ` \\ or ! in single quotes", fn() {
        // Act
        let actual_value =
          [
            "say \"hi\"",
            "costs $5",
            "runs `ls`",
            "1 \\/ 2",
            "wow!",
          ]
          |> map(format_shell_argument)

        // Assert
        actual_value
        |> should
        |> match_equal([
          "'say \"hi\"'",
          "'costs $5'",
          "'runs `ls`'",
          "'1 \\/ 2'",
          "'wow!'",
        ])
        |> require_match("these characters need single quotes")
      }),
      it("writes a ' in single quotes as '\\''", fn() {
        // Act
        let actual_value = format_command(["Cart", "it's $5"])

        // Assert
        actual_value
        |> should
        |> match_equal("gleam test -- --only 'Cart/it'\\''s $5'")
        |> require_match("a ' should end and start the single quotes")
      }),
    ]),
    group("the selection", [
      it("runs only the test of a test path", fn() {
        // Act
        let actual_value =
          new([forecast_tests(), tasks_tests()])
          |> paths_that_ran(["--only", bergen])

        // Assert
        actual_value
        |> should
        |> match_equal([bergen])
        |> require_match("only the Bergen test should run")
      }),
      it("runs each test of a group path", fn() {
        // Act
        let actual_value =
          new([forecast_tests(), tasks_tests()])
          |> paths_that_ran(["--only", "Forecast/alerts"])

        // Assert
        actual_value
        |> should
        |> match_equal([
          "Forecast/alerts/warns about wind",
          "Forecast/alerts/warns about rain",
        ])
        |> require_match("the tests of the group should run")
      }),
      it("runs each test of a suite path", fn() {
        // Act
        let actual_value =
          new([tasks_tests(), forecast_tests()])
          |> paths_that_ran(["--only", "Tasks"])

        // Assert
        actual_value
        |> should
        |> match_equal(["Tasks/adds a task"])
        |> require_match("the tests of the suite should run")
      }),
      it("runs the tests of each path", fn() {
        // Act
        let actual_value =
          new([forecast_tests(), tasks_tests()])
          |> paths_that_ran(["--only", "Tasks", "--only", bergen])

        // Assert
        actual_value
        |> should
        |> match_equal([bergen, "Tasks/adds a task"])
        |> require_match("the tests of both paths should run")
      }),
      it("runs only the tests that set_test_filter keeps too", fn() {
        // Act
        let actual_value =
          new([forecast_tests(), tasks_tests()])
          |> set_test_filter(smoke_only)
          |> paths_that_ran(["--only", "Forecast/alerts"])

        // Assert
        actual_value
        |> should
        |> match_equal(["Forecast/alerts/warns about wind"])
        |> require_match("the path and the filter should both select")
      }),
      it("runs the hooks of the suite and the group of the test", fn() {
        // Arrange
        let events = new_subject()
        let suite =
          describe("Forecast", [
            before_all(fn() { record(events, "suite before_all") }),
            after_all(fn() { record(events, "suite after_all") }),
            group("alerts", [
              before_all(fn() { record(events, "group before_all") }),
              before_each(fn() { record(events, "before_each") }),
              after_each(fn() { record(events, "after_each") }),
              after_all(fn() { record(events, "group after_all") }),
              it("warns about wind", fn() {
                // Act
                let outcome = AssertionOk

                // Assert
                Ok(outcome)
              }),
              it("warns about rain", fn() {
                // Act
                let outcome = AssertionOk

                // Assert
                Ok(outcome)
              }),
            ]),
          ])

        let ran =
          new([suite])
          |> paths_that_ran(["--only", "Forecast/alerts/warns about wind"])

        // Act
        let actual_value = #(ran, received(events))

        // Assert
        actual_value
        |> should
        |> match_equal(
          #(["Forecast/alerts/warns about wind"], [
            "suite before_all",
            "group before_all",
            "before_each",
            "after_each",
            "group after_all",
            "suite after_all",
          ]),
        )
        |> require_match("each hook around the test should run one time")
      }),
    ]),
    group("a path that selects no test", [
      it("gives the error that the runner guide shows", fn() {
        // Arrange
        let error =
          validate_selected_paths(
            [
              OnlyPath(text: "Forecast/gives the forecast for Olso", names: [
                "Forecast",
                "gives the forecast for Olso",
              ]),
            ],
            [
              ["Forecast", "gives the forecast for Oslo"],
              ["Forecast", "gives the forecast for Lisbon"],
              ["Forecast", "reports a city that the API does not know"],
              ["Alert feed", "reads the message of each alert"],
              ["Tasks", "lists a new task as open"],
              ["Tasks", "completes tasks in one transaction"],
              ["Tasks", "rolls back when one task does not exist"],
              ["Tasks", "gives the share token of a task"],
            ],
          )
        let shown =
          read("test/fixtures/only_unknown_path.txt")
          |> result.map_error(error_to_string)

        // Act
        let actual_value = #(
          result.map_error(error, format_selection_error),
          shown,
        )

        // Assert
        actual_value
        |> should
        |> match_equal(#(Error("\n" <> result.unwrap(shown, "") <> "\n"), shown))
        |> require_match("the error should be the text in the runner guide")
      }),
      it("gives the error of the command line before any check", fn() {
        // Act
        let actual_value =
          validate_paths(["--only"], [
            ["Forecast", "gives the forecast for Bergen"],
          ])

        // Assert
        actual_value
        |> result.map_error(format_selection_error)
        |> should
        |> match_equal(Error(
          "\n--only needs a path\n"
          <> "  The command line ends after --only.\n"
          <> "  Fix: put the path of a test, a group or a suite after --only, for example: gleam test -- --only \"Suite/group/test\"\n\n",
        ))
        |> require_match("a wrong command line should be an error")
      }),
      it("is an error that shows the closest paths", fn() {
        // Act
        let actual_value =
          validate_selected_paths(
            [
              OnlyPath(text: "Forecast/gives the forcast for Bergen", names: [
                "Forecast",
                "gives the forcast for Bergen",
              ]),
            ],
            [
              ["Forecast", "gives the forecast for Bergen"],
              ["Forecast", "gives the forecast for Oslo"],
              ["Tasks", "adds a task"],
            ],
          )

        // Assert
        actual_value
        |> result.map_error(format_selection_error)
        |> should
        |> match_equal(Error(
          "\nNo test has the --only path \"Forecast/gives the forcast for Bergen\"\n"
          <> "  Closest paths:\n"
          <> "    gleam test -- --only \"Forecast/gives the forecast for Bergen\"\n"
          <> "    gleam test -- --only \"Forecast/gives the forecast for Oslo\"\n"
          <> "    gleam test -- --only \"Forecast\"\n"
          <> "  Fix: use the full path: the suite name, the group names and the test name, joined with /. Write a / in a name as \\/.\n\n",
        ))
        |> require_match("the error should list the three closest paths")
      }),
      it("is an error that says the run has no tests", fn() {
        // Act
        let actual_value =
          validate_selected_paths(
            [OnlyPath(text: "Forecast", names: ["Forecast"])],
            [],
          )

        // Assert
        actual_value
        |> result.map_error(format_selection_error)
        |> should
        |> match_equal(Error(
          "\nNo test has the --only path \"Forecast\"\n"
          <> "  The run has no tests.\n"
          <> "  Fix: use the full path: the suite name, the group names and the test name, joined with /. Write a / in a name as \\/.\n\n",
        ))
        |> require_match("the error should say that there is no test")
      }),
    ]),
    group("the reporters", [
      it(
        "bdd prints the command under a failed unit test and in Failures",
        fn() {
          // Act
          let actual_value =
            render(full_config(), report_of([bergen_failure()]))

          // Assert
          actual_value
          |> should
          |> match_equal(
            bergen_failure_text
            <> "\nFailures:\n"
            <> bergen_failure_text
            <> "\nSummary: 1 run, 1 failed, 0 passed in 0ms\n",
          )
          |> require_match("the command should be under the failure, two times")
        },
      ),
      it("bdd prints the command under a failed scenario", fn() {
        // Act
        let actual_value =
          render(full_config(), report_of([cart_scenario_failure()]))

        // Assert
        actual_value
        |> should
        |> match_equal(
          cart_failure_text
          <> "\nFailures:\n"
          <> cart_failure_text
          <> "\nSummary: 1 run, 1 failed, 0 passed in 0ms\n",
        )
        |> require_match("the scenario path is the feature and scenario names")
      }),
      it(
        "the Gherkin reporter prints the command under a failed scenario",
        fn() {
          // Act
          let actual_value =
            gherkin.format(report_of([cart_scenario_failure()]))

          // Assert
          actual_value
          |> should
          |> match_equal(
            "Feature: Shopping cart\n"
            <> "  Scenario: adds an item ✗\n"
            <> "      ✗ step\n"
            <> "        Step: Then the cart has 2 items (line 7)\n"
            <> "        Message: expected 2 items\n"
            <> "      Run it alone: gleam test -- --only \"Shopping cart/adds an item\"\n"
            <> "\nSummary: 1 run, 1 failed, 0 passed in 0ms\n",
          )
          |> require_match("the Gherkin report should show the command")
        },
      ),
      it("JSON has the path and the command of each test", fn() {
        // Act
        let actual_value = json.format(report_of([bergen_failure()]))

        // Assert
        actual_value
        |> should
        |> match_substring(
          "\"full_name\":[\"Forecast\",\"gives the forecast for Bergen\"],"
          <> "\"only_path\":\"Forecast/gives the forecast for Bergen\","
          <> "\"run_alone\":\"gleam test -- --only \\\"Forecast/gives the forecast for Bergen\\\"\",",
        )
        |> require_match("JSON should have only_path and run_alone")
      }),
    ]),
    group("the real command line", [
      it("runs only the test of the path", fn() {
        // Act
        let actual_value =
          run_main_with_arguments("dream_test@only_mains", "forecast_run", [
            "--only",
            bergen,
          ])

        // Assert
        actual_value
        |> should
        |> match_equal(#(0, "ran: Forecast/gives the forecast for Bergen\n"))
        |> require_match("only the passing Bergen test should run")
      })
        |> with_child_timeout,
      it("ends the program with status 1 for an unknown path", fn() {
        // Act
        let actual_value =
          run_main_with_arguments("dream_test@only_mains", "forecast_run", [
            "--only",
            "Forecast/Bergen",
          ])

        // Assert
        actual_value
        |> should
        |> match_equal(#(
          1,
          "\nNo test has the --only path \"Forecast/Bergen\"\n"
            <> "  Closest paths:\n"
            <> "    gleam test -- --only \"Forecast\"\n"
            <> "    gleam test -- --only \"Forecast/gives the forecast for Bergen\"\n"
            <> "    gleam test -- --only \"Forecast/gives the forecast for Oslo\"\n"
            <> "  Fix: use the full path: the suite name, the group names and the test name, joined with /. Write a / in a name as \\/.\n\n",
        ))
        |> require_match("no test should run, and the error should show")
      })
        |> with_child_timeout,
    ]),
  ])
}

@external(erlang, "dream_test_coverage_test_ffi", "run_measured_main_with_arguments_in_new_vm")
fn run_main_with_arguments(
  module: String,
  function: String,
  arguments: List(String),
) -> #(Int, String)

const bergen = "Forecast/gives the forecast for Bergen"

fn forecast_tests() {
  describe("Forecast", [
    it("gives the forecast for Bergen", fn() {
      // Act
      let outcome = AssertionOk

      // Assert
      Ok(outcome)
    }),
    it("gives the forecast for Oslo", fn() {
      // Act
      let outcome = AssertionOk

      // Assert
      Ok(outcome)
    }),
    group("alerts", [
      it("warns about wind", fn() {
        // Act
        let outcome = AssertionOk

        // Assert
        Ok(outcome)
      })
        |> with_tags(["smoke"]),
      it("warns about rain", fn() {
        // Act
        let outcome = AssertionOk

        // Assert
        Ok(outcome)
      }),
    ]),
  ])
}

fn tasks_tests() {
  describe("Tasks", [
    it("adds a task", fn() {
      // Act
      let outcome = AssertionOk

      // Assert
      Ok(outcome)
    }),
  ])
}

/// The paths of the tests that ran with these arguments.
fn paths_that_ran(
  builder: RunBuilder,
  arguments: List(String),
) -> List(String) {
  builder
  |> set_arguments(arguments)
  |> silent()
  |> run()
  |> get_tests
  |> map(path_of_result)
}

fn path_of_result(result: TestResult) -> String {
  format_path(get_full_name(result.groups, result.name))
}

fn full_config() -> BddReporterConfig {
  BddReporterConfig(color: False, mode: BddFull)
}

fn smoke_only(info: TestInfo) -> Bool {
  contains(info.tags, "smoke")
}

fn failed_result(
  groups: List(String),
  name: String,
  failure: AssertionFailure,
  kind: TestKind,
) -> TestResult {
  TestResult(
    name: name,
    groups: groups,
    status: Failed,
    duration_ms: 0,
    tags: [],
    failures: [failure],
    kind: kind,
  )
}

fn bergen_failure() -> TestResult {
  failed_result(
    ["Forecast"],
    "gives the forecast for Bergen",
    AssertionFailure(
      operator: "be_ok",
      message: "Bergen should have a forecast",
      payload: None,
    ),
    Unit,
  )
}

fn cart_scenario_failure() -> TestResult {
  failed_result(
    ["Shopping cart"],
    "adds an item",
    AssertionFailure(
      operator: "step",
      message: "expected 2 items",
      payload: Some(StepFailure(
        keyword: "Then",
        text: "the cart has 2 items",
        file: None,
        line: Some(7),
        cause: None,
      )),
    ),
    GherkinScenario(
      scenario_id: "cart#1",
      feature: Some("Shopping cart"),
      rule: None,
    ),
  )
}

fn record(events: Subject(String), event: String) -> Result(Nil, String) {
  send(events, event)
  Ok(Nil)
}

/// Every message in the queue of `subject`, oldest first.
fn received(subject: Subject(String)) -> List(String) {
  received_loop(subject, [])
}

fn received_loop(
  subject: Subject(String),
  collected: List(String),
) -> List(String) {
  case receive(subject, 0) {
    Ok(text) -> received_loop(subject, [text, ..collected])
    Error(Nil) -> reverse(collected)
  }
}
