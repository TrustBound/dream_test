//// Pending tests: a name with no body, for a test skeleton.

import dream_test/context.{value}
import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/reporters/bdd
import dream_test/reporters/json
import dream_test/reporters/summary.{count}
import dream_test/runner.{new, run, silent}
import dream_test/types.{
  type RunReport, type Status, type TestResult, Passed, Pending, failed,
  get_tests,
}
import dream_test/unit.{describe, it}
import dream_test/unit_context
import gleam/list.{length, map}
import gleam/string.{contains}

pub fn tests() {
  describe("pending tests", [
    it("unit.pending gives the status Pending and the run passes", fn() {
      // Arrange
      let report = run_skeleton()

      // Act
      let actual_value = #(
        map(get_tests(report), name_status_and_failures),
        failed(report),
        count(report).pending,
      )

      // Assert
      actual_value
      |> should
      |> match_equal(#(
        [
          #("adds an item", Passed, 0),
          #("removes an item", Pending, 0),
          #("empties the cart", Pending, 0),
        ],
        False,
        2,
      ))
      |> require_match("pending tests should not fail the run")
    }),

    it("unit_context.pending gives the status Pending", fn() {
      // Act
      let actual_value =
        new([
          unit_context.describe("context", value(41), [
            unit_context.pending("gets the context later"),
          ]),
        ])
        |> silent()
        |> run()
        |> get_tests
        |> map(name_status_and_failures)

      // Assert
      actual_value
      |> should
      |> match_equal([#("gets the context later", Pending, 0)])
      |> require_match("the context test should be pending")
    }),

    it("the bdd report marks a pending test with ~", fn() {
      // Act
      let actual_value =
        run_skeleton()
        |> bdd.format
        |> contains("~ removes an item")

      // Assert
      actual_value
      |> should
      |> match_equal(True)
      |> require_match("the bdd report should mark the pending test")
    }),

    it("the JSON report gives the status pending", fn() {
      // Act
      let actual_value =
        run_skeleton()
        |> json.format
        |> contains("\"status\":\"pending\"")

      // Assert
      actual_value
      |> should
      |> match_equal(True)
      |> require_match("the JSON report should say pending")
    }),
  ])
}

fn run_skeleton() -> RunReport {
  new([
    describe("Cart", [
      it("adds an item", fn() {
        // Act
        let outcome = succeed()

        // Assert
        Ok(outcome)
      }),
      unit.pending("removes an item"),
      unit.pending("empties the cart"),
    ]),
  ])
  |> silent()
  |> run()
}

fn name_status_and_failures(result: TestResult) -> #(String, Status, Int) {
  #(result.name, result.status, length(result.failures))
}
