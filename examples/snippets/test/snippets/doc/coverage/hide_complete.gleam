import dream_test/coverage.{type CoverageConfig, hide_complete, new}

pub fn hide_fully_covered_files() -> CoverageConfig {
  new()
  |> hide_complete()
}
