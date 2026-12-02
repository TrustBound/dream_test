import dream_test/coverage.{type CoverageConfig, exclude_with_reason, new}

pub fn exclude_generated_code_with_reason() -> CoverageConfig {
  new()
  |> exclude_with_reason(
    pattern: "src/app/generated/**",
    reason: "generated from the database schema",
  )
}
