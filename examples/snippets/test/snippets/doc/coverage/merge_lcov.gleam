import dream_test/coverage.{type CoverageConfig, merge_lcov, new}

pub fn merge_server_coverage() -> CoverageConfig {
  new()
  |> merge_lcov("build/coverage/servers/*.info")
}
