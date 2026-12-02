import dream_test/coverage.{type CoverageConfig, new, show_missing}

pub fn list_missing_lines() -> CoverageConfig {
  new()
  |> show_missing()
}
