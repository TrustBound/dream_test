import dream_test/coverage.{
  type CoverageConfig, new, set_minimum_percent, set_minimum_percent_per_file,
}

pub fn require_seventy_percent_in_each_file() -> CoverageConfig {
  new()
  |> set_minimum_percent(90.0)
  |> set_minimum_percent_per_file(70.0)
}
