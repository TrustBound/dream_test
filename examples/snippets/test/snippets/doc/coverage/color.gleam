import dream_test/coverage.{type CoverageConfig, color, new, show_missing}

pub fn print_missing_lines_in_colour() -> CoverageConfig {
  new()
  |> show_missing()
  |> color()
}
