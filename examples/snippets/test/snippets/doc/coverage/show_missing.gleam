import dream_test/coverage.{type CoverageConfig, new, set_show_missing}

pub fn list_missing_lines() -> CoverageConfig {
  new()
  |> set_show_missing()
}
