import dream_test/gherkin/steps.{
  type StepContext, Action, Check, find_step, format_step_error, get_int, new,
  then,
}
import dream_test/gherkin/types.{ThenPhase}
import dream_test/matchers.{
  build_failure, match_equal, require_match, should, succeed,
}
import dream_test/types.{type AssertionResult} as _
import gleam/result.{map_error, try}

pub fn then_definition_is_a_check() -> Result(AssertionResult, String) {
  let registry =
    new(initial: 0)
    |> then("I should have {int} items", step_should_have)

  use matched <- try(
    find_step(registry, ThenPhase, "I should have 3 items")
    |> map_error(format_step_error),
  )

  case matched.handler {
    Action(_) -> Ok(build_failure("a Then definition is never an action"))
    Check(_) -> Ok(succeed())
  }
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
