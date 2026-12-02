import dream_test/coverage.{
  type CoverageConfig, minimum_percent, minimum_percent_per_file, new,
}

pub fn require_seventy_percent_in_each_file() -> CoverageConfig {
  new()
  |> minimum_percent(90.0)
  |> minimum_percent_per_file(70.0)
}
