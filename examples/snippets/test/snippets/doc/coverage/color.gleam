import dream_test/coverage.{type CoverageConfig, color, new, set_show_missing}

pub fn print_missing_lines_in_colour() -> CoverageConfig {
  new()
  |> set_show_missing()
  |> color()
}
