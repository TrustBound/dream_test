import dream_test/gherkin/steps.{type StepContext, format_step_error, get_int}
import gleam/result.{map_error}

pub fn step_int(_value: Int, context: StepContext) -> Result(Int, String) {
  get_int(context.captures, 0) |> map_error(format_step_error)
}
