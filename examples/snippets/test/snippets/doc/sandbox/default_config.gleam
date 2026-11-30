import dream_test/internal/sandbox.{type SandboxConfig}

pub fn config_for_most_tests() -> SandboxConfig {
  sandbox.default_config()
}
