import dream_test/coverage.{
  type CoverageConfig, cobertura_path, html_file, html_path, json_path,
  markdown_path, new,
}

pub fn write_every_format() -> CoverageConfig {
  new()
  |> json_path("build/coverage/coverage.json")
  |> cobertura_path("build/coverage/cobertura.xml")
  |> markdown_path("build/coverage/coverage.md")
  |> html_path("build/coverage/html")
  |> html_file("build/coverage/all.html")
}
