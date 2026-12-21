import dream_test/coverage.{type CoverageConfig, new, set_source_directory}

pub fn measure_the_app_folder() -> CoverageConfig {
  new()
  |> set_source_directory("src/app")
}
