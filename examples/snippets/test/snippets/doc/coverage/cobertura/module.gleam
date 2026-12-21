import dream_test/coverage.{type CoverageConfig, new, set_cobertura_path}

pub fn write_cobertura_xml() -> CoverageConfig {
  new()
  |> set_cobertura_path("build/coverage/cobertura.xml")
}
