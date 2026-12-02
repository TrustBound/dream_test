import dream_test/coverage.{type CoverageConfig, exclude, new}

pub fn exclude_generated_and_ffi_files() -> CoverageConfig {
  new()
  |> exclude("src/app/generated/**")
  |> exclude("src/**/*_ffi.erl")
}
