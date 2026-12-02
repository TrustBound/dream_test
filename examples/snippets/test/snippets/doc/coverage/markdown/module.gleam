import dream_test/coverage.{type CoverageConfig, markdown_path, new}

pub fn write_job_summary(summary_path: String) -> CoverageConfig {
  new()
  |> markdown_path(summary_path)
}
