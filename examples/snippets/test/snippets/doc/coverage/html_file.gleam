import dream_test/coverage.{type CoverageConfig, html_file, new}

pub fn write_one_html_page() -> CoverageConfig {
  new()
  |> html_file("build/coverage/all.html")
}
