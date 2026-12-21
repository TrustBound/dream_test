import dream_test/gherkin/parser.{parse_file}
import dream_test/gherkin/steps.{
  type StepContext, build_feature_suite, format_step_error, get_int, given, new,
  then, when,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type AssertionResult}
import gleam/result.{map_error, try}

pub fn cart_feature_suite() -> TestSuite {
  let assert Ok(feature) = parse_file("test/features/shopping_cart.feature")

  let registry =
    new(initial: 0)
    |> given("I have {int} items in my cart", step_have_items)
    |> when("I add {int} more items", step_add_items)
    |> then("I should have {int} items total", step_should_have)

  build_feature_suite(registry: registry, feature: feature)
}

fn step_have_items(_count: Int, context: StepContext) -> Result(Int, String) {
  get_int(context.captures, 0) |> map_error(format_step_error)
}

fn step_add_items(count: Int, context: StepContext) -> Result(Int, String) {
  use added <- try(get_int(context.captures, 0) |> map_error(format_step_error))
  Ok(count + added)
}

fn step_should_have(
  count: Int,
  context: StepContext,
) -> Result(AssertionResult, String) {
  use expected <- try(
    get_int(context.captures, 0) |> map_error(format_step_error),
  )
  count
  |> should
  |> match_equal(expected)
  |> require_match("Cart count mismatch")
}
