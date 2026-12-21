import dream_test/coverage.{type CoverageConfig, add_lcov_source, new}

pub fn merge_server_coverage() -> CoverageConfig {
  new()
  |> add_lcov_source("build/coverage/servers/*.info")
}
