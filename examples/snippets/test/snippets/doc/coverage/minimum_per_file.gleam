import dream_test/coverage.{
  get_minimum_per_file, new, set_minimum_percent_per_file,
}
import gleam/option.{type Option}

pub fn minimum_per_file_is_seventy() -> Option(Float) {
  new()
  |> set_minimum_percent_per_file(70.0)
  |> get_minimum_per_file()
  // -> Some(70.0)
}
