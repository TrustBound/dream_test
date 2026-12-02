import dream_test/gherkin/steps.{
  type StepContext, Action, Check, find_step, get_int, new, then,
}
import dream_test/gherkin/types.{ThenPhase}
import dream_test/matchers.{be_equal, fail_with, or_fail_with, should, succeed}
import dream_test/types.{type AssertionResult} as _
import gleam/result.{try}

fn step_should_have(
  count: Int,
  context: StepContext,
) -> Result(AssertionResult, String) {
  use expected <- try(get_int(context.captures, 0))
  count
  |> should
  |> be_equal(expected)
  |> or_fail_with("Cart count mismatch")
}

pub fn then_definition_is_a_check() -> Result(AssertionResult, String) {
  let registry =
    new(initial: 0)
    |> then("I should have {int} items", step_should_have)

  use matched <- try(find_step(registry, ThenPhase, "I should have 3 items"))

  case matched.handler {
    Action(_) -> Ok(fail_with("a Then definition is never an action"))
    Check(_) -> Ok(succeed())
  }
}
