import dream_test/gherkin/steps.{
  type StepContext, type StepRegistry, format_step_error, get_int, new, then,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult}
import gleam/result.{map_error, try}

pub fn count_check_steps() -> StepRegistry(Int) {
  new(initial: 0)
  |> then("I should have {int} items", step_should_have)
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
