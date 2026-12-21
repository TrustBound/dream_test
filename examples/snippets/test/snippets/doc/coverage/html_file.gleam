import dream_test/coverage.{type CoverageConfig, new, set_html_file}

pub fn write_one_html_page() -> CoverageConfig {
  new()
  |> set_html_file("build/coverage/all.html")
}
