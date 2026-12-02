import dream_test/coverage.{type CoverageConfig, markdown_path, new}

pub fn write_markdown_table() -> CoverageConfig {
  new()
  |> markdown_path("build/coverage/coverage.md")
}
