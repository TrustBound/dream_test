import dream_test/gherkin/steps.{type StepContext, format_step_error, get_string}
import gleam/result.{map_error}

pub fn step_string(
  _value: String,
  context: StepContext,
) -> Result(String, String) {
  get_string(context.captures, 0) |> map_error(format_step_error)
}
