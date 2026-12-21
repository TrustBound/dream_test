import dream_test/reporters/bdd
import dream_test/runner.{
  run, set_allow_no_tests, set_exit_on_failure, set_results_reporters,
  set_test_filter,
}
import dream_test/types.{type TestInfo}
import gleam/list.{contains}
import snippets/guides/writing_tests_cart.{tests}

pub fn only_smoke(info: TestInfo) -> Bool {
  contains(info.tags, "smoke")
}

pub fn without_integration(info: TestInfo) -> Bool {
  !contains(info.tags, "integration")
}

pub fn main() {
  runner.new([tests()])
  |> set_test_filter(only_smoke)
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}

/// A filter with a typo in its tag: it keeps no test.
pub fn only_smoek(info: TestInfo) -> Bool {
  contains(info.tags, "smoek")
}

pub fn main_with_typo() {
  runner.new([tests()])
  |> set_test_filter(only_smoek)
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}

/// A filter for the migration tests. The cart suite has none, and this
/// runner allows a run with no test.
pub fn only_migrations(info: TestInfo) -> Bool {
  contains(info.tags, "migration")
}

pub fn main_allowing_no_tests() {
  runner.new([tests()])
  |> set_test_filter(only_migrations)
  |> set_results_reporters([bdd.new()])
  |> set_allow_no_tests()
  |> set_exit_on_failure()
  |> run()
}
