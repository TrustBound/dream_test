import dream_test/coverage.{type CoverageConfig, json_path, new}

pub fn write_json_summary() -> CoverageConfig {
  new()
  |> json_path("build/coverage/coverage.json")
}
