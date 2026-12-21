import dream_test/coverage.{type CoverageConfig, new, set_json_path}

pub fn write_json_summary() -> CoverageConfig {
  new()
  |> set_json_path("build/coverage/coverage.json")
}
