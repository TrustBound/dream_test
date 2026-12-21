import dream_test/gherkin/feature.{feature, given, scenario, then, when}
import dream_test/gherkin/steps.{type StepContext, format_step_error, get_int}
import dream_test/matchers.{match_equal, require_match, should}
import gleam/result.{map_error, try}

pub fn tests() {
  let steps =
    steps.new(initial: 0)
    |> steps.given("I have {int} items", fn(_cart: Int, context: StepContext) {
      get_int(context.captures, 0) |> map_error(format_step_error)
    })
    |> steps.when("I add {int} more", fn(cart: Int, context: StepContext) {
      use added <- try(
        get_int(context.captures, 0) |> map_error(format_step_error),
      )
      Ok(cart + added)
    })
    |> steps.then(
      "I should have {int} items",
      fn(cart: Int, context: StepContext) {
        use expected <- try(
          get_int(context.captures, 0) |> map_error(format_step_error),
        )
        cart
        |> should
        |> match_equal(expected)
        |> require_match("Cart count mismatch")
      },
    )

  feature("Shopping Cart", steps, [
    scenario("Adding items", [
      given("I have 3 items"),
      when("I add 2 more"),
      then("I should have 5 items"),
    ]),
  ])
}
