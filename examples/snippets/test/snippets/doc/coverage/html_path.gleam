import dream_test/coverage.{type CoverageConfig, new, set_html_path}

pub fn write_html_pages() -> CoverageConfig {
  new()
  |> set_html_path("build/coverage/html")
}
