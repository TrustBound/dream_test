import dream_test/gherkin/steps.{type StepContext, format_step_error, get_float}
import gleam/result.{map_error}

pub fn step_float(
  _value: Float,
  context: StepContext,
) -> Result(Float, String) {
  get_float(context.captures, 0) |> map_error(format_step_error)
}
