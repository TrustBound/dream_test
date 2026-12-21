import dream_test/coverage.{type CoverageConfig, new, omit_with_reason}

pub fn exclude_generated_code_with_reason() -> CoverageConfig {
  new()
  |> omit_with_reason(
    pattern: "src/app/generated/**",
    reason: "generated from the database schema",
  )
}
