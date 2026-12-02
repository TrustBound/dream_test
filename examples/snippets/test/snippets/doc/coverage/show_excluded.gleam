import dream_test/coverage.{type CoverageConfig, new, show_excluded}

pub fn list_excluded_files_and_lines() -> CoverageConfig {
  new()
  |> show_excluded()
}
