//// One run with suites whose contexts have different types.

import dream_test/context
import dream_test/gherkin/feature.{feature, given, scenario, then}
import dream_test/gherkin/steps.{type StepContext, format_step_error, get_string}
import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/parallel.{default_config}
import dream_test/runner.{
  add_after_each_test, add_before_each_test, add_suites, add_suites_with_config,
  run, set_max_concurrency, silent,
}
import dream_test/types.{
  type Status, type TestInfo, type TestResult, Passed, get_full_name, get_tests,
}
import dream_test/unit.{describe, it}
import dream_test/unit_context
import gleam/erlang/process.{type Subject, new_subject, receive, send}
import gleam/list.{map, reverse}
import gleam/result

pub fn tests() {
  describe("mixed suites", [
    it("runner.new runs a unit, a context and a feature suite", fn() {
      // Act
      let actual_value =
        runner.new([plain_suite(), number_suite(), word_feature()])
        |> silent()
        |> run()
        |> get_tests
        |> map(full_name_and_status)

      // Assert
      actual_value
      |> should
      |> match_equal(all_passed())
      |> require_match("each suite should run with its own context")
    }),

    it("add_suites adds suites with another context type", fn() {
      // Act
      let actual_value =
        runner.new([plain_suite()])
        |> add_suites([number_suite()])
        |> add_suites_with_config(config: default_config(), suites: [
          word_feature(),
        ])
        |> silent()
        |> run()
        |> get_tests
        |> map(full_name_and_status)

      // Assert
      actual_value
      |> should
      |> match_equal(all_passed())
      |> require_match("added suites should keep their own context")
    }),

    it("add_before_each_test gets the TestInfo of a test of each suite", fn() {
      // Arrange
      let names = new_subject()
      runner.new([plain_suite(), number_suite(), word_feature()])
      |> set_max_concurrency(1)
      |> add_before_each_test(fn(info) { send_name(names, info) })
      |> silent()
      |> run()

      // Act
      let actual_value = receive_names(names, [])

      // Assert
      actual_value
      |> should
      |> match_equal(all_names())
      |> require_match("the hook should get each test")
    }),

    it("add_after_each_test gets the TestInfo of a test of each suite", fn() {
      // Arrange
      let names = new_subject()
      runner.new([plain_suite(), number_suite(), word_feature()])
      |> set_max_concurrency(1)
      |> add_after_each_test(fn(info) { send_name(names, info) })
      |> silent()
      |> run()

      // Act
      let actual_value = receive_names(names, [])

      // Assert
      actual_value
      |> should
      |> match_equal(all_names())
      |> require_match("the hook should get each test")
    }),
  ])
}

fn plain_suite() {
  describe("plain", [
    it("passes", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

fn number_suite() {
  unit_context.describe("number", context.value(41), [
    unit_context.it("gets 41", check_number),
  ])
}

fn check_number(number: Int) {
  // Act
  let actual_value = number

  // Assert
  actual_value
  |> should
  |> match_equal(41)
  |> require_match("the test should get 41")
}

fn word_feature() {
  let registry =
    steps.new(initial: "")
    |> steps.given("the word {string}", set_word)
    |> steps.then("the word is {string}", check_word)
  feature("word", registry, [
    scenario("keeps a word", [
      given("the word \"dream\""),
      then("the word is \"dream\""),
    ]),
  ])
}

fn set_word(_word: String, context: StepContext) {
  get_string(context.captures, 0) |> result.map_error(format_step_error)
}

fn check_word(word: String, context: StepContext) {
  use expected <- result.try(
    get_string(context.captures, 0) |> result.map_error(format_step_error),
  )
  word
  |> should
  |> match_equal(expected)
  |> require_match("the scenario should keep the word")
}

fn all_passed() -> List(#(List(String), Status)) {
  map(all_names(), passed)
}

fn all_names() -> List(List(String)) {
  [["plain", "passes"], ["number", "gets 41"], ["word", "keeps a word"]]
}

fn passed(name: List(String)) -> #(List(String), Status) {
  #(name, Passed)
}

fn full_name_and_status(result: TestResult) -> #(List(String), Status) {
  #(get_full_name(result.groups, result.name), result.status)
}

fn send_name(names: Subject(List(String)), info: TestInfo) {
  send(names, get_full_name(info.groups, info.name))
  Ok(Nil)
}

fn receive_names(
  names: Subject(List(String)),
  received_rev: List(List(String)),
) -> List(List(String)) {
  case receive(names, 0) {
    Ok(name) -> receive_names(names, [name, ..received_rev])
    Error(Nil) -> reverse(received_rev)
  }
}
