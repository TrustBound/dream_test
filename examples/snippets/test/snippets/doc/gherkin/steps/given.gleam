import dream_test/gherkin/steps.{
  type StepContext, type StepRegistry, format_step_error, get_int, given, new,
}
import gleam/result.{map_error}

pub fn count_steps() -> StepRegistry(Int) {
  new(initial: 0) |> given("I have {int} items", step_count)
}

fn step_count(_count: Int, context: StepContext) -> Result(Int, String) {
  get_int(context.captures, 0) |> map_error(format_step_error)
}
