import dream_test/gherkin/steps.{
  type StepContext, count_captures, find_step, format_step_error, get_int, given,
  new,
}
import dream_test/gherkin/types.{GivenPhase}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult} as _
import gleam/result.{map_error, try}

pub fn item_count_step_has_one_capture() -> Result(AssertionResult, String) {
  let registry = new(initial: 0) |> given("I have {int} items", step_count)

  use matched <- try(
    find_step(registry, GivenPhase, "I have 3 items")
    |> map_error(format_step_error),
  )

  count_captures(matched.captures)
  |> should
  |> match_equal(1)
  |> require_match("expected exactly one capture")
}

fn step_count(_count: Int, context: StepContext) -> Result(Int, String) {
  get_int(context.captures, 0) |> map_error(format_step_error)
}
