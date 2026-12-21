import dream_test/gherkin/feature.{but, feature, given, scenario, then, when}
import dream_test/gherkin/steps.{type StepContext, format_step_error, get_int}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import gleam/result.{map_error, try}

pub fn tests() {
  let steps =
    steps.new(initial: 0)
    |> steps.given("I have {int} items in my cart", step_have_items)
    |> steps.when("I add {int} more items", step_add_items)
    |> steps.then("I should have {int} items total", step_should_have)

  feature("Shopping Cart", steps, [
    scenario("Adding items to cart", [
      given("I have 3 items in my cart"),
      when("I add 2 more items"),
      then("I should have 5 items total"),
      but("I should have 5 items total"),
    ]),
  ])
}

pub fn main() {
  runner.new([tests()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}

fn step_have_items(_cart: Int, context: StepContext) {
  get_int(context.captures, 0) |> map_error(format_step_error)
}

fn step_add_items(cart: Int, context: StepContext) {
  use to_add <- try(
    get_int(context.captures, 0) |> map_error(format_step_error),
  )
  Ok(cart + to_add)
}

fn step_should_have(cart: Int, context: StepContext) {
  use expected <- try(
    get_int(context.captures, 0) |> map_error(format_step_error),
  )
  cart
  |> should
  |> match_equal(expected)
  |> require_match("Cart count mismatch")
}
