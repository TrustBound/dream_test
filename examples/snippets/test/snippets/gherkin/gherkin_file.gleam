import dream_test/gherkin/parser.{parse_file}
import dream_test/gherkin/steps.{
  type StepContext, build_feature_suite, format_step_error, get_int,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import gleam/result.{map_error, try}

pub type Cart {
  Cart(server_running: Bool, items: Int)
}

pub fn tests() {
  // Define the steps and the state each scenario starts from
  let steps =
    steps.new(initial: Cart(server_running: False, items: 0))
    |> steps.given("the server is running", step_server_running)
    |> steps.given("the cart is empty", step_empty_cart)
    |> steps.when("I add {int} items", step_add_items)
    |> steps.then("the cart should have {int} items", step_verify_count)

  // Parse the .feature file
  let assert Ok(feature) = parse_file("test/cart.feature")

  // Make a suite from the Feature
  build_feature_suite(registry: steps, feature: feature)
}

pub fn main() {
  runner.new([tests()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}

fn step_server_running(cart: Cart, _context: StepContext) {
  Ok(Cart(..cart, server_running: True))
}

fn step_empty_cart(cart: Cart, _context: StepContext) {
  Ok(Cart(..cart, items: 0))
}

fn step_add_items(cart: Cart, context: StepContext) {
  use to_add <- try(
    get_int(context.captures, 0) |> map_error(format_step_error),
  )
  Ok(Cart(..cart, items: cart.items + to_add))
}

fn step_verify_count(cart: Cart, context: StepContext) {
  use expected <- try(
    get_int(context.captures, 0) |> map_error(format_step_error),
  )
  cart.items
  |> should
  |> match_equal(expected)
  |> require_match("Cart count mismatch")
}
