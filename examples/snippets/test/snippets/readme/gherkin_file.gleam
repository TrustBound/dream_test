import dream_test/gherkin/parser.{parse_file}
import dream_test/gherkin/steps.{
  type StepContext, build_feature_suite, format_step_error, get_int,
}
import dream_test/matchers.{match_equal, require_match, should}
import gleam/result.{map_error, try}

pub fn tests() {
  let steps =
    steps.new(initial: 0)
    |> steps.given("I have {int} items in my cart", step_have_items)
    |> steps.when("I add {int} more items", step_add_items)
    |> steps.then("I should have {int} items total", step_verify_count)

  let assert Ok(feature) = parse_file("test/features/shopping_cart.feature")
  build_feature_suite(registry: steps, feature: feature)
}

fn step_have_items(_cart: Int, context: StepContext) {
  get_int(context.captures, 0) |> map_error(format_step_error)
}

fn step_add_items(cart: Int, context: StepContext) {
  use added <- try(get_int(context.captures, 0) |> map_error(format_step_error))
  Ok(cart + added)
}

fn step_verify_count(cart: Int, context: StepContext) {
  use expected <- try(
    get_int(context.captures, 0) |> map_error(format_step_error),
  )
  cart
  |> should
  |> match_equal(expected)
  |> require_match("Cart count mismatch")
}
