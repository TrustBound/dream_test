import dream_test/coverage.{
  type CoverageConfig, new, omit_with_reason, require_exclusion_reasons,
}

pub fn require_a_reason_for_each_exclusion() -> CoverageConfig {
  new()
  |> omit_with_reason(pattern: "src/app/generated/**", reason: "generated code")
  |> require_exclusion_reasons()
}
