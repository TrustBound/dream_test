import dream_test/sandbox.{type SandboxConfig, default_config, set_crash_reports}

pub fn debugging_config() -> SandboxConfig {
  default_config() |> set_crash_reports()
}
