import dream_test/coverage.{type CoverageConfig, minimum_percent, new}

pub fn require_eighty_percent() -> CoverageConfig {
  new()
  |> minimum_percent(80.0)
}
