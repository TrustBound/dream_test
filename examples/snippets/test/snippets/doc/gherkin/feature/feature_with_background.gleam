import dream_test/gherkin/feature.{
  and, background, build_with_background, given, scenario, set_tags, then, when,
}
import dream_test/gherkin/steps.{type StepContext, format_step_error, get_int}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type AssertionResult}
import gleam/result.{map_error, try}

pub type Cart {
  Cart(server_running: Bool, items: Int)
}

pub fn shopping_cart_feature() -> TestSuite {
  let steps =
    steps.new(initial: Cart(server_running: False, items: 0))
    |> steps.given("the server is running", step_server_running)
    |> steps.given("the cart is empty", step_empty_cart)
    |> steps.when("I add {int} items", step_add_items)
    |> steps.then("the cart should have {int} items", step_verify_count)

  let bg = background([given("the server is running")])

  build_with_background("Shopping Cart", steps, bg, [
    scenario("Adding items", [
      given("the cart is empty"),
      when("I add 3 items"),
      then("the cart should have 3 items"),
    ])
      |> set_tags(["smoke"]),
    scenario("Adding more items", [
      given("the cart is empty"),
      when("I add 2 items"),
      and("I add 3 items"),
      then("the cart should have 5 items"),
    ]),
  ])
}

fn step_server_running(
  cart: Cart,
  _context: StepContext,
) -> Result(Cart, String) {
  Ok(Cart(..cart, server_running: True))
}

fn step_empty_cart(cart: Cart, _context: StepContext) -> Result(Cart, String) {
  Ok(Cart(..cart, items: 0))
}

fn step_add_items(cart: Cart, context: StepContext) -> Result(Cart, String) {
  use added <- try(get_int(context.captures, 0) |> map_error(format_step_error))
  Ok(Cart(..cart, items: cart.items + added))
}

fn step_verify_count(
  cart: Cart,
  context: StepContext,
) -> Result(AssertionResult, String) {
  use expected <- try(
    get_int(context.captures, 0) |> map_error(format_step_error),
  )
  cart.items
  |> should
  |> match_equal(expected)
  |> require_match("Cart count mismatch")
}
