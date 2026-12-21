//// Pending tests: a name with no body, for a test skeleton.

import dream_test/context.{value}
import dream_test/matchers.{be_equal, or_fail_with, should, succeed}
import dream_test/reporters/bdd
import dream_test/reporters/json
import dream_test/reporters/summary.{count}
import dream_test/runner.{new, run, silent}
import dream_test/types.{
  type RunReport, type Status, type TestResult, Passed, Pending, failed,
  report_tests,
}
import dream_test/unit.{describe, it}
import dream_test/unit_context
import gleam/list.{length, map}
import gleam/string.{contains}

pub fn tests() {
  describe("pending tests", [
    it("unit.pending gives the status Pending and the run passes", fn() {
      let report = run_skeleton()
      #(
        map(report_tests(report), name_status_and_failures),
        failed(report),
        count(report).pending,
      )
      |> should
      |> be_equal(#(
        [
          #("adds an item", Passed, 0),
          #("removes an item", Pending, 0),
          #("empties the cart", Pending, 0),
        ],
        False,
        2,
      ))
      |> or_fail_with("pending tests should not fail the run")
    }),

    it("unit_context.pending gives the status Pending", fn() {
      new([
        unit_context.describe("context", value(41), [
          unit_context.pending("gets the context later"),
        ]),
      ])
      |> silent()
      |> run()
      |> report_tests
      |> map(name_status_and_failures)
      |> should
      |> be_equal([#("gets the context later", Pending, 0)])
      |> or_fail_with("the context test should be pending")
    }),

    it("the bdd report marks a pending test with ~", fn() {
      run_skeleton()
      |> bdd.format
      |> contains("~ removes an item")
      |> should
      |> be_equal(True)
      |> or_fail_with("the bdd report should mark the pending test")
    }),

    it("the JSON report gives the status pending", fn() {
      run_skeleton()
      |> json.format
      |> contains("\"status\":\"pending\"")
      |> should
      |> be_equal(True)
      |> or_fail_with("the JSON report should say pending")
    }),
  ])
}

fn run_skeleton() -> RunReport {
  new([
    describe("Cart", [
      it("adds an item", fn() { Ok(succeed()) }),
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
