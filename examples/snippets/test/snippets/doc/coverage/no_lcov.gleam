import dream_test/coverage.{type CoverageConfig, new, no_lcov}

pub fn skip_the_lcov_file() -> CoverageConfig {
  new()
  |> no_lcov()
}
