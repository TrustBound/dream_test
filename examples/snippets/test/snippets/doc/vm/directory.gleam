import dream_test/vm.{type VmConfig, directory, new}

pub fn in_the_fixtures_folder() -> VmConfig {
  new()
  |> directory("test/fixtures")
}
