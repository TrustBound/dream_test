import dream_test/vm.{type VmConfig, new, set_timeout_ms}

pub fn with_one_minute() -> VmConfig {
  new()
  |> set_timeout_ms(60_000)
}
