import dream_test/coverage.{type CoverageConfig, new, set_lcov_path}

pub fn write_lcov_to_unit_file() -> CoverageConfig {
  new()
  |> set_lcov_path("build/coverage/unit.lcov")
}
