import dream_test/coverage.{
  type CoverageConfig, exclude_with_reason, new, require_exclusion_reasons,
}

pub fn require_a_reason_for_each_exclusion() -> CoverageConfig {
  new()
  |> exclude_with_reason(
    pattern: "src/app/generated/**",
    reason: "generated code",
  )
  |> require_exclusion_reasons()
}
