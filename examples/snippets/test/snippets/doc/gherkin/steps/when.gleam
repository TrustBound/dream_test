import dream_test/gherkin/steps.{
  type StepContext, type StepRegistry, format_step_error, get_int, new, when,
}
import gleam/result.{map_error, try}

pub fn add_steps() -> StepRegistry(Int) {
  new(initial: 0) |> when("I add {int} items", step_add)
}

fn step_add(count: Int, context: StepContext) -> Result(Int, String) {
  use added <- try(get_int(context.captures, 0) |> map_error(format_step_error))
  Ok(count + added)
}
