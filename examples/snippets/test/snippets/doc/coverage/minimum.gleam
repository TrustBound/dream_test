import dream_test/coverage.{minimum, minimum_percent, new}
import gleam/option.{type Option}

pub fn minimum_is_eighty() -> Option(Float) {
  new()
  |> minimum_percent(80.0)
  |> minimum()
  // -> Some(80.0)
}
