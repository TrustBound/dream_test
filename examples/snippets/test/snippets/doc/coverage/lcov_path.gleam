import dream_test/coverage.{type CoverageConfig, lcov_path, new}

pub fn write_lcov_to_unit_file() -> CoverageConfig {
  new()
  |> lcov_path("build/coverage/unit.lcov")
}
