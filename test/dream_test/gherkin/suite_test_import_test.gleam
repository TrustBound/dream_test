//// The tests of `steps.to_suite` work next to an unqualified
//// `dream_test/types.Group`. `steps.Group` and `types.Group` have the same
//// name, so this module writes them qualified: `steps.Group(...)`.

import dream_test/gherkin/parser.{parse_string}
import dream_test/gherkin/steps.{
  type StepContext, type StepRegistry, Node, Scenarios, build_suite,
  format_step_error, get_int, then,
}
import dream_test/gherkin/types as gherkin_types
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{set_max_concurrency, silent}
import dream_test/suite.{type TestSuite}
import dream_test/types.{
  type RunReport, type Status, type TestResult, Group, Passed, get_full_name,
  get_tests,
}
import dream_test/unit.{describe, it}
import dream_test/unit_context
import gleam/list.{map}
import gleam/result

pub fn tests() {
  describe("steps.SuiteTest next to dream_test/types.Group", [
    it("builds and runs a suite from every kind of test", fn() {
      // Act
      let actual_value =
        build_suite(registry: registry(), name: "Shop", tags: [], tests: [
          steps.Feature(shop_feature("Cart")),
          Scenarios(shop_feature("Stock")),
          steps.Group(name: "Billing", tags: [], tests: [
            steps.Feature(shop_feature("Invoice")),
          ]),
          Node(
            Group(name: "Plain", tags: [], tests: [
              unit_context.it("starts from 3", starts_from_3),
            ]),
          ),
        ])
        |> run
        |> statuses

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(["Shop", "has 3 items"], Passed),
        #(["Shop", "Cart", "has 3 items"], Passed),
        #(["Shop", "Billing", "Invoice", "has 3 items"], Passed),
        #(["Shop", "Plain", "starts from 3"], Passed),
      ])
      |> require_match("every test should run and pass")
    }),
  ])
}

fn registry() -> StepRegistry(Int) {
  steps.new(initial: 3)
  |> then("the shop has {int} items", assert_items)
}

fn shop_feature(name: String) -> gherkin_types.Feature {
  let assert Ok(parsed) =
    parse_string(
      "Feature: "
      <> name
      <> "\nScenario: has 3 items\n  Then the shop has 3 items\n",
    )
  parsed
}

fn run(test_suite: TestSuite) -> RunReport {
  runner.new([test_suite])
  |> set_max_concurrency(1)
  |> silent()
  |> runner.run()
}

fn statuses(report: RunReport) -> List(#(List(String), Status)) {
  map(get_tests(report), name_and_status)
}

fn assert_items(items: Int, context: StepContext) {
  case get_int(context.captures, 0) |> result.map_error(format_step_error) {
    Ok(expected) ->
      items
      |> should
      |> match_equal(expected)
      |> require_match("the shop should have the items")
    Error(message) -> Error(message)
  }
}

fn starts_from_3(items: Int) {
  // Act
  let actual_value = items

  // Assert
  actual_value
  |> should
  |> match_equal(3)
  |> require_match("the test should start from 3")
}

fn name_and_status(result: TestResult) -> #(List(String), Status) {
  #(get_full_name(result.groups, result.name), result.status)
}
