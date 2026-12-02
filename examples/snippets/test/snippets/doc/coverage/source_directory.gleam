import dream_test/coverage.{type CoverageConfig, new, source_directory}

pub fn measure_the_app_folder() -> CoverageConfig {
  new()
  |> source_directory("src/app")
}
