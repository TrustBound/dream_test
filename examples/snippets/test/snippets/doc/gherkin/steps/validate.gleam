import dream_test/gherkin/steps.{
  type StepContext, format_step_error, get_int, given, new, validate,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult}
import gleam/result.{map_error}

pub fn duplicate_pattern_is_an_error() -> Result(AssertionResult, String) {
  new(initial: 0)
  |> given("I have {int} items", step_count)
  |> given("I have {int} items", step_count)
  |> validate
  |> map_error(format_step_error)
  |> should
  |> match_equal(Error(
    "Duplicate step definition: Given \"I have {int} items\" is already defined. Each pattern can have one definition for each of Given, When and Then.",
  ))
  |> require_match("expected a duplicate step definition error")
}

fn step_count(_count: Int, context: StepContext) -> Result(Int, String) {
  get_int(context.captures, 0) |> map_error(format_step_error)
}
