import dream_test/coverage.{type CoverageConfig, new, set_markdown_path}

pub fn write_job_summary(summary_path: String) -> CoverageConfig {
  new()
  |> set_markdown_path(summary_path)
}
