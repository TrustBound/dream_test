//// The start of a context suite: `dream_test/context`, and the labels of
//// `describe` and `group`.

import dream_test/context.{setup}
import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/runner.{run, set_max_concurrency, silent}
import dream_test/suite.{build_from_tree}
import dream_test/types.{
  type RunReport, type Status, type TestResult, FixedContext, Passed,
  SetupFailed, get_full_name, get_hook_failures, get_tests, tree,
}
import dream_test/unit.{describe, it}
import dream_test/unit_context.{before_each}
import gleam/erlang/process.{type Subject, new_subject, receive, send}
import gleam/int.{to_string}
import gleam/list.{map, reverse}

pub fn tests() {
  describe("dream_test/context", [
    it("context.value gives the same value to each test", fn() {
      // Arrange
      let events = new_subject()
      let report =
        runner.new([
          unit_context.describe("numbers", context.value(41), [
            unit_context.it("first", fn(value) {
              // Act
              let outcome = report_value(events, "first", value)

              // Assert
              outcome
            }),
            unit_context.it("second", fn(value) {
              // Act
              let outcome = report_value(events, "second", value)

              // Assert
              outcome
            }),
          ]),
        ])
        |> set_max_concurrency(1)
        |> silent()
        |> run()

      // Act
      let actual_value = #(
        statuses(report),
        get_hook_failures(report),
        receive_all(events, []),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(
        #(
          [#(["numbers", "first"], Passed), #(["numbers", "second"], Passed)],
          [],
          ["first got 41", "second got 41"],
        ),
      )
      |> require_match("each test should get 41")
    }),

    it("context.value is the value that before_each changes", fn() {
      // Arrange
      let events = new_subject()
      let report =
        runner.new([
          unit_context.describe("numbers", context.value(41), [
            before_each(fn(value) { Ok(value + 1) }),
            unit_context.it("first", fn(value) {
              // Act
              let outcome = report_value(events, "first", value)

              // Assert
              outcome
            }),
          ]),
        ])
        |> silent()
        |> run()

      // Act
      let actual_value = #(statuses(report), receive_all(events, []))

      // Assert
      actual_value
      |> should
      |> match_equal(#([#(["numbers", "first"], Passed)], ["first got 42"]))
      |> require_match("the test should get 42")
    }),

    it("context.setup runs once, and the teardown gets its value last", fn() {
      // Arrange
      let events = new_subject()
      let report =
        runner.new([
          unit_context.describe(
            "server",
            setup(
              fn() {
                send(events, "setup")
                Ok(7)
              },
              teardown: fn(value) {
                send(events, "teardown got " <> to_string(value))
                Ok(Nil)
              },
            ),
            [
              unit_context.it("first", fn(value) {
                // Act
                let outcome = report_value(events, "first", value)

                // Assert
                outcome
              }),
              unit_context.it("second", fn(value) {
                // Act
                let outcome = report_value(events, "second", value)

                // Assert
                outcome
              }),
            ],
          ),
        ])
        |> set_max_concurrency(1)
        |> silent()
        |> run()

      // Act
      let actual_value = #(
        statuses(report),
        get_hook_failures(report),
        receive_all(events, []),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(
        #(
          [#(["server", "first"], Passed), #(["server", "second"], Passed)],
          [],
          ["setup", "first got 7", "second got 7", "teardown got 7"],
        ),
      )
      |> require_match("the setup should run once and the teardown last")
    }),

    it("a context.setup error fails each test with its text", fn() {
      // Arrange
      let report =
        runner.new([
          unit_context.describe(
            "server",
            setup(fn() { Error("port in use") }, teardown: fn(_value: Int) {
              Ok(Nil)
            }),
            [
              unit_context.it("first", fn(_value) {
                // Act
                let outcome = succeed()

                // Assert
                Ok(outcome)
              }),
              unit_context.it("second", fn(_value) {
                // Act
                let outcome = succeed()

                // Assert
                Ok(outcome)
              }),
            ],
          ),
        ])
        |> silent()
        |> run()

      // Act
      let actual_value = map(get_tests(report), name_status_and_messages)

      // Assert
      actual_value
      |> should
      |> match_equal([
        #("first", SetupFailed, ["port in use"]),
        #("second", SetupFailed, ["port in use"]),
      ])
      |> require_match("each test should fail with the setup error")
    }),

    it("describe and group take their tests with the label tests", fn() {
      // Arrange
      let suites = [
        unit_context.describe(
          name: "context",
          context: setup(setup: fn() { Ok(1) }, teardown: fn(_value) { Ok(Nil) }),
          tests: [
            unit_context.group(name: "group", tests: [
              unit_context.it("passes", fn(_value) {
                // Act
                let outcome = succeed()

                // Assert
                Ok(outcome)
              }),
            ]),
          ],
        ),
        unit.describe(name: "unit", tests: [
          unit.group(name: "group", tests: [
            unit.it("passes", fn() {
              // Act
              let outcome = succeed()

              // Assert
              Ok(outcome)
            }),
          ]),
        ]),
        suite.new(
          name: "new",
          tags: [],
          tests: [
            unit_context.it("passes", fn(_value) {
              // Act
              let outcome = succeed()

              // Assert
              Ok(outcome)
            }),
          ],
          context: FixedContext(Nil),
        ),
        build_from_tree(
          tree(name: "tree", initial: Nil, tests: [
            unit_context.it("passes", fn(_value) {
              // Act
              let outcome = succeed()

              // Assert
              Ok(outcome)
            }),
          ]),
        ),
      ]

      // Act
      let actual_value =
        runner.new(suites)
        |> silent()
        |> run()
        |> statuses

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(["context", "group", "passes"], Passed),
        #(["unit", "group", "passes"], Passed),
        #(["new", "passes"], Passed),
        #(["tree", "passes"], Passed),
      ])
      |> require_match("each suite should run its test")
    }),
  ])
}

fn report_value(events: Subject(String), name: String, value: Int) {
  send(events, name <> " got " <> to_string(value))
  Ok(succeed())
}

fn statuses(report: RunReport) -> List(#(List(String), Status)) {
  map(get_tests(report), full_name_and_status)
}

fn full_name_and_status(result: TestResult) -> #(List(String), Status) {
  #(get_full_name(result.groups, result.name), result.status)
}

fn name_status_and_messages(
  result: TestResult,
) -> #(String, Status, List(String)) {
  #(
    result.name,
    result.status,
    map(result.failures, fn(failure) { failure.message }),
  )
}

fn receive_all(
  events: Subject(String),
  received: List(String),
) -> List(String) {
  case receive(events, 0) {
    Ok(event) -> receive_all(events, [event, ..received])
    Error(Nil) -> reverse(received)
  }
}
