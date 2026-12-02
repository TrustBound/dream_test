import dream_test/coverage.{minimum_per_file, minimum_percent_per_file, new}
import gleam/option.{type Option}

pub fn minimum_per_file_is_seventy() -> Option(Float) {
  new()
  |> minimum_percent_per_file(70.0)
  |> minimum_per_file()
  // -> Some(70.0)
}
