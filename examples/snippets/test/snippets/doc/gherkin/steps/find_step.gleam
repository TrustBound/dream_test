import dream_test/gherkin/steps.{
  type StepContext, capture_count, find_step, get_int, given, new,
}
import dream_test/gherkin/types.{GivenPhase}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/types.{type AssertionResult} as _
import gleam/result.{try}

fn step_count(_count: Int, context: StepContext) -> Result(Int, String) {
  get_int(context.captures, 0)
}

pub fn item_count_step_has_one_capture() -> Result(AssertionResult, String) {
  let registry = new(initial: 0) |> given("I have {int} items", step_count)

  use matched <- try(find_step(registry, GivenPhase, "I have 3 items"))

  capture_count(matched.captures)
  |> should
  |> be_equal(1)
  |> or_fail_with("expected exactly one capture")
}
