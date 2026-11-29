import dream_test/vm.{type VmConfig, arguments, new}

pub fn greet_ada() -> VmConfig {
  new()
  |> arguments(["greet", "Ada"])
}
