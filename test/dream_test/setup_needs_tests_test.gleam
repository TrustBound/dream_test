//// Black-box tests of the rule that a setup runs only for tests that run.
////
//// A setup hook, and its teardown hook, runs only when at least one of
//// the tests that it serves runs. The rule is the same with and without
//// `runner.filter_tests`.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{
  type RunBuilder, add_after_all_suites, add_after_each_suite,
  add_before_all_suites, add_before_each_suite, new, run, set_test_filter,
  silent,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{
  type AssertionResult, type RunReport, type SuiteInfo, type TestInfo,
  AssertionOk,
}
import dream_test/unit.{after_all, before_all, describe, group, it}
import gleam/erlang/process.{type Subject, new_subject, receive, send}
import gleam/list.{reverse}

pub fn tests() {
  describe("a setup runs only for tests that run", [
    it("a suite with no test runs no before_all or after_all", fn() {
      // Arrange
      let calls = new_subject()

      // Act
      let actual_value =
        describe("empty", [
          before_all(fn() { record(calls, "before_all") }),
          after_all(fn() { record(calls, "after_all") }),
        ])
        |> run_silent
        |> fn(_report) { received(calls, []) }

      // Assert
      actual_value
      |> should
      |> match_equal([])
      |> require_match("no hook should run for a suite with no test")
    }),

    it("a group with no test runs no before_all or after_all", fn() {
      // Arrange
      let calls = new_subject()

      // Act
      let actual_value =
        describe("suite", [
          group("empty", [
            before_all(fn() { record(calls, "before_all") }),
            after_all(fn() { record(calls, "after_all") }),
          ]),
          it("passes", passes),
        ])
        |> run_silent
        |> fn(_report) { received(calls, []) }

      // Assert
      actual_value
      |> should
      |> match_equal([])
      |> require_match("no hook should run for a group with no test")
    }),

    it("a suite with no test runs no add_before_each_suite", fn() {
      // Arrange
      let calls = new_subject()

      // Act
      let actual_value =
        new([
          describe("empty", []),
          describe("full", [it("passes", passes)]),
        ])
        |> add_before_each_suite(fn(info) { record_suite(calls, info) })
        |> add_after_each_suite(fn(info) { record_suite(calls, info) })
        |> silent()
        |> run()
        |> fn(_report) { received(calls, []) }

      // Assert
      actual_value
      |> should
      |> match_equal(["full", "full"])
      |> require_match(
        "the suite hooks should run only for the suite with a test",
      )
    }),

    it("a run with no test runs no add_before_all_suites", fn() {
      // Arrange
      let calls = new_subject()

      // Act
      let actual_value =
        new([describe("empty", [])])
        |> all_suites_hooks(calls)
        |> silent()
        |> run()
        |> fn(_report) { received(calls, []) }

      // Assert
      actual_value
      |> should
      |> match_equal([])
      |> require_match("no run hook should run when no test runs")
    }),

    it("a filter that keeps no test runs no add_before_all_suites", fn() {
      // Arrange
      let calls = new_subject()

      // Act
      let actual_value =
        new([describe("full", [it("passes", passes)])])
        |> all_suites_hooks(calls)
        |> set_test_filter(keep_no_test)
        |> silent()
        |> run()
        |> fn(_report) { received(calls, []) }

      // Assert
      actual_value
      |> should
      |> match_equal([])
      |> require_match("no run hook should run when the filter keeps no test")
    }),
  ])
}

fn run_silent(suite: TestSuite) -> RunReport {
  new([suite])
  |> silent()
  |> run()
}

fn all_suites_hooks(builder: RunBuilder, calls: Subject(String)) -> RunBuilder {
  builder
  |> add_before_all_suites(fn(_suites) { record(calls, "before_all_suites") })
  |> add_after_all_suites(fn(_suites) { record(calls, "after_all_suites") })
}

fn record(calls: Subject(String), call: String) -> Result(Nil, String) {
  send(calls, call)
  Ok(Nil)
}

fn record_suite(
  calls: Subject(String),
  info: SuiteInfo,
) -> Result(Nil, String) {
  record(calls, info.name)
}

/// The calls that the hooks recorded, in order.
fn received(
  calls: Subject(String),
  received_rev: List(String),
) -> List(String) {
  case receive(calls, 0) {
    Ok(call) -> received(calls, [call, ..received_rev])
    Error(Nil) -> reverse(received_rev)
  }
}

fn passes() -> Result(AssertionResult, String) {
  // Act
  let outcome = AssertionOk

  // Assert
  Ok(outcome)
}

fn keep_no_test(_info: TestInfo) -> Bool {
  False
}
