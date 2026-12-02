import dream_test/coverage.{lcov_file, new}
import gleam/option.{type Option}

pub fn default_lcov_file() -> Option(String) {
  new()
  |> lcov_file()
  // -> Some("build/coverage/lcov.info")
}
