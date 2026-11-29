import dream_test/vm.{type VmConfig, new, timeout_ms}

pub fn with_one_minute() -> VmConfig {
  new()
  |> timeout_ms(60_000)
}
