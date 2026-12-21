//// The BDD reporter and the Gherkin reporter put the `Feature:` heading on
//// the same group: the group of the Feature that a scenario came from.

import dream_test/file.{write}
import dream_test/gherkin/discover.{features, load_feature_suite, set_registry}
import dream_test/gherkin/feature.{scenario}
import dream_test/gherkin/parser.{parse_string}
import dream_test/gherkin/steps.{
  type StepContext, type StepRegistry, Feature, Group, Scenarios,
  build_feature_suite, build_suite, format_step_error, get_int,
}
import dream_test/gherkin/types as gherkin_types
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd.{render}
import dream_test/reporters/gherkin.{format_scenarios}
import dream_test/reporters/types.{BddFull, BddReporterConfig} as _
import dream_test/runner.{silent}
import dream_test/suite.{type TestSuite}
import dream_test/types.{
  type RunReport, GherkinScenario, Passed, TestResult, get_tests, run_report,
}
import dream_test/unit.{describe, group, it}
import gleam/list.{map}
import gleam/option.{None}
import gleam/result

pub fn tests() {
  describe("Feature headings", [
    group("a feature suite inside suite.group", [
      it("bdd labels the Feature group", fn() {
        // Act
        let actual_value = bdd_text(outer_group_suite())

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Outer
  Feature: Cart
    ✓ Scenario: has 3 items
    Rule: Discounts
      ✓ Scenario: still 3 items

Summary: 2 run, 0 failed, 2 passed in 0ms
",
        )
        |> require_match("Cart should be the Feature, not Outer")
      }),
      it("gherkin labels the Feature group", fn() {
        // Act
        let actual_value = gherkin_text(outer_group_suite())

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Feature: Cart
  Scenario: has 3 items ✓
  Rule: Discounts
    Scenario: still 3 items ✓
",
        )
        |> require_match("Cart should be the Feature")
      }),
    ]),
    group("steps.build_feature_suite", [
      it("bdd labels the top-level group as the Feature", fn() {
        // Act
        let actual_value =
          bdd_text(build_feature_suite(
            registry: registry(),
            feature: cart_feature(),
          ))

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Feature: Cart
  ✓ Scenario: has 3 items
  Rule: Discounts
    ✓ Scenario: still 3 items

Summary: 2 run, 0 failed, 2 passed in 0ms
",
        )
        |> require_match("the top-level group should be Feature: Cart")
      }),
      it("gherkin labels the top-level group as the Feature", fn() {
        // Act
        let actual_value =
          gherkin_text(build_feature_suite(
            registry: registry(),
            feature: cart_feature(),
          ))

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Feature: Cart
  Scenario: has 3 items ✓
  Rule: Discounts
    Scenario: still 3 items ✓
",
        )
        |> require_match("the top-level group should be Feature: Cart")
      }),
    ]),
    group("an inline feature.feature", [
      it("bdd labels the top-level group as the Feature", fn() {
        // Act
        let actual_value = bdd_text(inline_suite())

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Feature: Cart
  ✓ Scenario: has 3 items

Summary: 1 run, 0 failed, 1 passed in 0ms
",
        )
        |> require_match("the inline feature should be Feature: Cart")
      }),
      it("gherkin labels the top-level group as the Feature", fn() {
        // Act
        let actual_value = gherkin_text(inline_suite())

        // Assert
        actual_value
        |> should
        |> match_equal("Feature: Cart\n  Scenario: has 3 items ✓\n")
        |> require_match("the inline feature should be Feature: Cart")
      }),
    ]),
    group("features from gherkin/discover", [
      it("bdd labels each Feature group", fn() {
        // Act
        let actual_value = bdd_text(discovered_suite())

        // Assert
        actual_value
        |> should
        |> match_equal(
          "my_tests
  Feature: Alpha
    ✓ Scenario: one
  Feature: Beta
    ✓ Scenario: one

Summary: 2 run, 0 failed, 2 passed in 0ms
",
        )
        |> require_match("Alpha and Beta should be the Features")
      }),
      it("gherkin labels each Feature group", fn() {
        // Act
        let actual_value = gherkin_text(discovered_suite())

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Feature: Alpha
  Scenario: one ✓
Feature: Beta
  Scenario: one ✓
",
        )
        |> require_match("Alpha and Beta should be the Features")
      }),
    ]),
    group("scenarios in a group beside a Feature", [
      it("bdd labels only the Feature group", fn() {
        // Act
        let actual_value = bdd_text(shop_suite())

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Shop
  Billing
    ✓ Scenario: has 3 items
    Rule: Discounts
      ✓ Scenario: still 3 items
  Feature: Cart
    ✓ Scenario: has 3 items
    Rule: Discounts
      ✓ Scenario: still 3 items

Summary: 4 run, 0 failed, 4 passed in 0ms
",
        )
        |> require_match("Billing is no Feature, Cart is")
      }),
      it("gherkin labels only the Feature group", fn() {
        // Act
        let actual_value = gherkin_text(shop_suite())

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Shop > Billing
  Scenario: has 3 items ✓
  Rule: Discounts
    Scenario: still 3 items ✓
Feature: Cart
  Scenario: has 3 items ✓
  Rule: Discounts
    Scenario: still 3 items ✓
",
        )
        |> require_match("Billing is no Feature, Cart is")
      }),
    ]),
    group("a scenario built with feature: None", [
      it("bdd labels no group", fn() {
        // Act
        let actual_value =
          render(
            config: BddReporterConfig(color: False, mode: BddFull),
            report: report_of_scenario_without_feature(),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(
          "Shop
  Billing
    ✓ Scenario: pays

Summary: 1 run, 0 failed, 1 passed in 0ms
",
        )
        |> require_match("a scenario in no Feature should have no Feature")
      }),
      it("gherkin writes the groups as the heading", fn() {
        // Act
        let actual_value =
          format_scenarios(get_tests(report_of_scenario_without_feature()))

        // Assert
        actual_value
        |> should
        |> match_equal("Shop > Billing\n  Scenario: pays ✓\n")
        |> require_match("a scenario in no Feature should have no Feature")
      }),
    ]),
  ])
}

fn report_of_scenario_without_feature() -> RunReport {
  run_report(
    tests: [
      TestResult(
        name: "pays",
        groups: ["Shop", "Billing"],
        status: Passed,
        duration_ms: 0,
        tags: [],
        failures: [],
        kind: GherkinScenario(scenario_id: "pays#1", feature: None, rule: None),
      ),
    ],
    hook_failures: [],
    reporter_crashes: [],
  )
}

// ============================================================================
// Suites
// ============================================================================

fn outer_group_suite() -> TestSuite {
  suite.group(name: "Outer", suites: [
    build_feature_suite(registry: registry(), feature: cart_feature()),
  ])
}

fn inline_suite() -> TestSuite {
  feature.feature(name: "Cart", registry: registry(), scenarios: [
    scenario(name: "has 3 items", inline_steps: [
      feature.then("the shop has 3 items"),
    ]),
  ])
}

fn discovered_suite() -> TestSuite {
  let _ =
    write(
      "test/tmp/features/feature_heading_a.feature",
      "Feature: Alpha\nScenario: one\n  Then the shop has 3 items\n",
    )
  let _ =
    write(
      "test/tmp/features/feature_heading_b.feature",
      "Feature: Beta\nScenario: one\n  Then the shop has 3 items\n",
    )
  features("test/tmp/features/feature_heading_*.feature")
  |> set_registry(registry())
  |> load_feature_suite("my_tests")
}

fn shop_suite() -> TestSuite {
  let cart = cart_feature()
  build_suite(registry: registry(), name: "Shop", tags: [], tests: [
    Group("Billing", [], [Scenarios(cart)]),
    Feature(cart),
  ])
}

fn registry() -> StepRegistry(Int) {
  steps.new(initial: 3)
  |> steps.then("the shop has {int} items", assert_items)
}

fn cart_feature() -> gherkin_types.Feature {
  let assert Ok(parsed) =
    parse_string(
      "Feature: Cart\n"
      <> "Scenario: has 3 items\n  Then the shop has 3 items\n"
      <> "Rule: Discounts\n"
      <> "Scenario: still 3 items\n  Then the shop has 3 items\n",
    )
  parsed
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

// ============================================================================
// Reports
// ============================================================================

/// Run the suite, with each duration set to 0 so the text does not change.
fn run(test_suite: TestSuite) -> RunReport {
  let report =
    runner.new([test_suite])
    |> silent()
    |> runner.run()
  run_report(
    tests: map(get_tests(report), fn(result) {
      TestResult(..result, duration_ms: 0)
    }),
    hook_failures: [],
    reporter_crashes: [],
  )
}

fn bdd_text(test_suite: TestSuite) -> String {
  render(
    config: BddReporterConfig(color: False, mode: BddFull),
    report: run(test_suite),
  )
}

fn gherkin_text(test_suite: TestSuite) -> String {
  format_scenarios(get_tests(run(test_suite)))
}
