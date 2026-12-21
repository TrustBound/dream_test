import dream_test/coverage.{minimum, new, set_minimum_percent}
import gleam/option.{type Option}

pub fn minimum_is_eighty() -> Option(Float) {
  new()
  |> set_minimum_percent(80.0)
  |> minimum()
  // -> Some(80.0)
}
