import dream_test/coverage.{type CoverageConfig, new, omit_complete_files}

pub fn hide_fully_covered_files() -> CoverageConfig {
  new()
  |> omit_complete_files()
}
