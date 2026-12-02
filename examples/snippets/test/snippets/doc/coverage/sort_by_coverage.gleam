import dream_test/coverage.{type CoverageConfig, new, sort_by_coverage}

pub fn list_lowest_coverage_first() -> CoverageConfig {
  new()
  |> sort_by_coverage()
}
