import dream_test/internal/sandbox.{
  type SandboxConfig, default_config, with_crash_reports,
}

pub fn debugging_config() -> SandboxConfig {
  default_config() |> with_crash_reports()
}
