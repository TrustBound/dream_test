import dream_test/coverage.{type CoverageConfig, new, set_markdown_path}

pub fn write_markdown_table() -> CoverageConfig {
  new()
  |> set_markdown_path("build/coverage/coverage.md")
}
