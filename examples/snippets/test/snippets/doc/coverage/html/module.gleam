import dream_test/coverage.{type CoverageConfig, html_file, html_path, new}

pub fn write_html_pages() -> CoverageConfig {
  new()
  |> html_path("build/coverage/html")
  |> html_file("build/coverage/all.html")
}
