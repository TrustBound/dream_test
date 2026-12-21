import dream_test/coverage.{type CoverageConfig, new, set_minimum_percent}

pub fn require_eighty_percent() -> CoverageConfig {
  new()
  |> set_minimum_percent(80.0)
}
