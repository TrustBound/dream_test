import dream_test/gherkin/parser.{parse_string}
import dream_test/gherkin/steps.{
  type StepContext, type StepRegistry, Feature, Group, build_suite,
  create_with_setup, format_step_error, get_int, then,
}
import dream_test/gherkin/types
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import gleam/result.{map_error, try}

pub fn tests() -> TestSuite {
  case parse_string(cart_text), parse_string(stock_text) {
    Ok(cart), Ok(stock) -> shop_suite(cart, stock)
    _, _ -> describe("Shop", [it("parses", parse_failed)])
  }
}

const cart_text =
  "Feature: Cart
  Scenario: The shop is open
    Then the shop has 3 items
"

const stock_text =
  "Feature: Stock
  Scenario: The stock is full
    Then the shop has 3 items
"

fn open_shop() -> Result(Int, String) {
  Ok(3)
}

fn close_shop(_items: Int) -> Result(Nil, String) {
  Ok(Nil)
}

fn assert_items(items: Int, context: StepContext) {
  use expected <- try(
    get_int(context.captures, 0) |> map_error(format_step_error),
  )
  items
  |> should
  |> match_equal(expected)
  |> require_match("the shop should have the items")
}

fn shop_steps() -> StepRegistry(Int) {
  create_with_setup(setup: open_shop, teardown: close_shop)
  |> then("the shop has {int} items", assert_items)
}

/// Two Features in one suite: the setup runs one time for both.
fn shop_suite(cart: types.Feature, stock: types.Feature) -> TestSuite {
  build_suite(registry: shop_steps(), name: "Shop", tags: [], tests: [
    Feature(cart),
    Group(name: "Warehouse", tags: ["warehouse"], tests: [
      Feature(stock),
    ]),
  ])
}

fn parse_failed() {
  // Act
  let failure = "a feature text did not parse"

  // Assert
  Error(failure)
}
