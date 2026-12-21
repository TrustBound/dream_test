import dream_test/coverage.{type CoverageConfig, new, omit_lcov}

pub fn skip_the_lcov_file() -> CoverageConfig {
  new()
  |> omit_lcov()
}
