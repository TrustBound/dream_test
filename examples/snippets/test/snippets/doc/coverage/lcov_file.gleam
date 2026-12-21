import dream_test/coverage.{get_lcov_file, new}
import gleam/option.{type Option}

pub fn default_lcov_file() -> Option(String) {
  new()
  |> get_lcov_file()
  // -> Some("build/coverage/lcov.info")
}
