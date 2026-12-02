import dream_test/internal/sandbox.{type SandboxConfig, default_config}

pub fn config_for_most_tests() -> SandboxConfig {
  default_config()
}
