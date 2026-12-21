import dream_test/gherkin/feature.{feature, given, scenario, then, when}
import dream_test/gherkin/steps.{
  type StepContext, type StepRegistry, format_step_error, get_int,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/summary.{count}
import dream_test/runner.{run, silent}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import gleam/result.{map_error, try}

/// The steps of the shopping cart. The state of a scenario is the number
/// of items in the cart, and each scenario starts from 0.
pub fn cart_steps() -> StepRegistry(Int) {
  steps.new(initial: 0)
  |> steps.given("I have {int} items in my cart", have_items)
  |> steps.when("I add {int} more items", add_items)
  |> steps.then("I should have {int} items total", should_have_items)
}

pub fn have_items(_cart: Int, context: StepContext) -> Result(Int, String) {
  get_int(context.captures, 0) |> map_error(format_step_error)
}

pub fn add_items(cart: Int, context: StepContext) -> Result(Int, String) {
  use added <- try(get_int(context.captures, 0) |> map_error(format_step_error))
  Ok(cart + added)
}

/// A feature with a scenario that fails at a check, and one with a step
/// that no definition matches. `tests` checks that both scenarios fail,
/// so test discovery does not run this feature as a test.
pub fn failing_feature() -> TestSuite {
  feature("Shopping Cart", cart_steps(), [
    scenario("Adding items", [
      given("I have 3 items in my cart"),
      when("I add 1 more items"),
      then("I should have 5 items total"),
    ]),
    scenario("Removing items", [
      given("I have 3 items in my cart"),
      when("I remove 1 item"),
      then("I should have 2 items total"),
    ]),
  ])
}

pub fn tests() {
  describe("The failing cart feature", [
    it("fails both scenarios", fn() {
      // Act
      let report =
        runner.new([failing_feature()])
        |> silent()
        |> run()

      // Assert
      count(report).failed
      |> should
      |> match_equal(2)
      |> require_match("a failing check and an undefined step should fail")
    }),
  ])
}

fn should_have_items(cart: Int, context: StepContext) {
  use expected <- try(
    get_int(context.captures, 0) |> map_error(format_step_error),
  )
  cart
  |> should
  |> match_equal(expected)
  |> require_match("the cart should hold the expected number of items")
}
