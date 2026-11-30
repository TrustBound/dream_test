import dream_test/vm.{NotPublic, format_error}

pub fn explain_a_private_main() -> String {
  format_error(NotPublic(module: "app@cli_test", function: "run_cli"))
}
