//// Direct black-box tests of public items that other modules use for you:
//// `suite.new`, `types.FixedContext` and `types.ContextFromSetup` built by
//// hand, `types.AssertionPending` from a body, a fixed suite through
//// the public runner, and `parallel.run_tree` with a
//// `parallel.RunTreeConfig`.

import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/parallel.{RunTreeConfig, default_config, run_tree}
import dream_test/runner.{run, silent}
import dream_test/suite.{type TestSuite, name}
import dream_test/types.{
  type AssertionResult, type Status, type TestInfo, type TestResult,
  AssertionPending, ContextFromSetup, FixedContext, Passed, Pending,
  get_full_name, get_tests,
}
import dream_test/unit.{describe}
import dream_test/unit_context
import fixtures/suite_progress.{run_with_progress}
import gleam/erlang/process.{type Subject, new_subject, receive, send}
import gleam/int.{to_string}
import gleam/list.{map, reverse}
import gleam/option.{None}

pub fn tests() {
  describe("public plumbing", [
    unit.it("suite.new with FixedContext gives each test the value", fn() {
      // Act
      let actual_value =
        suite.new(
          name: "fixed",
          tags: ["tagged"],
          tests: [unit_context.it("gets 7", assert_seven)],
          context: FixedContext(7),
        )
        |> run_all

      // Assert
      actual_value
      |> should
      |> match_equal([#(["fixed", "gets 7"], Passed)])
      |> require_match("the test should get the fixed value")
    }),

    unit.it("suite.new keeps the name and the tags of the suite", fn() {
      // Arrange
      let made =
        suite.new(
          name: "fixed",
          tags: ["tagged"],
          tests: [unit_context.it("gets 7", assert_seven)],
          context: FixedContext(7),
        )

      // Act
      let actual_value = #(name(made), map(suite.tests(made), test_tags))

      // Assert
      actual_value
      |> should
      |> match_equal(#("fixed", [["tagged"]]))
      |> require_match("the suite should keep its name and tags")
    }),

    unit.it(
      "suite.new with ContextFromSetup runs the setup once and the teardown",
      fn() {
        // Arrange
        let calls = new_subject()

        // Act
        let actual_value =
          suite.new(
            name: "setup",
            tags: [],
            tests: [
              unit_context.it("first gets 7", assert_seven),
              unit_context.it("second gets 7", assert_seven),
            ],
            context: ContextFromSetup(
              setup: fn() { setup_seven(calls) },
              teardown: fn(value) { teardown(calls, value) },
            ),
          )
          |> run_all
          |> fn(results) { #(results, received(calls, [])) }

        // Assert
        actual_value
        |> should
        |> match_equal(
          #(
            [
              #(["setup", "first gets 7"], Passed),
              #(["setup", "second gets 7"], Passed),
            ],
            ["setup", "teardown 7"],
          ),
        )
        |> require_match("the setup should run once, then the teardown")
      },
    ),

    unit.it("a body that returns AssertionPending is Pending", fn() {
      // Act
      let actual_value =
        describe("skeleton", [unit.it("later", pending_body)])
        |> run_all

      // Assert
      actual_value
      |> should
      |> match_equal([#(["skeleton", "later"], Pending)])
      |> require_match("AssertionPending should give the status Pending")
    }),

    unit.it(
      "the public runner reports a fixed suite and its completed count",
      fn() {
        // Arrange
        let fixed =
          suite.new(
            name: "fixed",
            tags: [],
            tests: [unit_context.it("gets 7", assert_seven)],
            context: FixedContext(7),
          )
        // Act
        let actual_value = run_with_progress(fixed, "1/1")

        // Assert
        actual_value
        |> should
        |> match_equal(#([#(["fixed", "gets 7"], Passed)], True))
        |> require_match("the runner should report the result and reach 1/1")
      },
    ),

    unit.it("parallel.run_tree runs a tree inside its groups", fn() {
      // Arrange
      let names = new_subject()
      let ran =
        run_tree(
          RunTreeConfig(
            config: default_config(),
            groups: ["all"],
            name: "suite",
            tags: [],
            tests: [unit.it("passes", passes)],
            context: FixedContext(Nil),
            progress_reporter: None,
            write: ignore,
            total: 1,
            completed: 0,
            runner_before_each_test: [fn(info) { send_name(names, info) }],
            runner_after_each_test: [],
            outer_setups: [],
          ),
        )

      // Act
      let actual_value = #(
        map(ran.results, full_name_and_status),
        ran.completed,
        receive(names, 0),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(#(
        [#(["all", "suite", "passes"], Passed)],
        1,
        Ok(["all", "suite", "passes"]),
      ))
      |> require_match("run_tree should put the tree inside its groups")
    }),
  ])
}

fn assert_seven(value: Int) -> Result(AssertionResult, String) {
  // Act
  let actual_value = value

  // Assert
  actual_value
  |> should
  |> match_equal(7)
  |> require_match("the context should be 7")
}

fn setup_seven(calls: Subject(String)) -> Result(Int, String) {
  send(calls, "setup")
  Ok(7)
}

fn teardown(calls: Subject(String), value: Int) -> Result(Nil, String) {
  send(calls, "teardown " <> to_string(value))
  Ok(Nil)
}

fn pending_body() -> Result(AssertionResult, String) {
  // Act
  let outcome = AssertionPending

  // Assert
  Ok(outcome)
}

fn passes() -> Result(AssertionResult, String) {
  // Act
  let outcome = succeed()

  // Assert
  Ok(outcome)
}

fn send_name(
  names: Subject(List(String)),
  info: TestInfo,
) -> Result(Nil, String) {
  send(names, get_full_name(info.groups, info.name))
  Ok(Nil)
}

fn received(
  calls: Subject(String),
  received_rev: List(String),
) -> List(String) {
  case receive(calls, 0) {
    Ok(call) -> received(calls, [call, ..received_rev])
    Error(Nil) -> reverse(received_rev)
  }
}

fn run_all(made: TestSuite) -> List(#(List(String), Status)) {
  runner.new([made])
  |> silent()
  |> run()
  |> get_tests
  |> map(full_name_and_status)
}

fn full_name_and_status(result: TestResult) -> #(List(String), Status) {
  #(get_full_name(result.groups, result.name), result.status)
}

fn test_tags(info: TestInfo) -> List(String) {
  info.tags
}

fn ignore(_text: String) -> Nil {
  Nil
}
