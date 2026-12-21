import dream_test/coverage.{
  type CoverageConfig, new, set_cobertura_path, set_html_file, set_html_path,
  set_json_path, set_markdown_path,
}

pub fn write_every_format() -> CoverageConfig {
  new()
  |> set_json_path("build/coverage/coverage.json")
  |> set_cobertura_path("build/coverage/cobertura.xml")
  |> set_markdown_path("build/coverage/coverage.md")
  |> set_html_path("build/coverage/html")
  |> set_html_file("build/coverage/all.html")
}
