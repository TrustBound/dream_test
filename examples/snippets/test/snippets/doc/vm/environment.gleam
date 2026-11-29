import dream_test/vm.{type VmConfig, environment, new}

pub fn with_a_database_url() -> VmConfig {
  new()
  |> environment([#("DATABASE_URL", "postgres://localhost:5432/app_test")])
}
