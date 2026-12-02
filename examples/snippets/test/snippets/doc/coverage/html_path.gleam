import dream_test/coverage.{type CoverageConfig, html_path, new}

pub fn write_html_pages() -> CoverageConfig {
  new()
  |> html_path("build/coverage/html")
}
