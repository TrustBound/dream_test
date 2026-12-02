import dream_test/coverage.{type CoverageConfig, cobertura_path, new}

pub fn write_cobertura_xml() -> CoverageConfig {
  new()
  |> cobertura_path("build/coverage/cobertura.xml")
}
