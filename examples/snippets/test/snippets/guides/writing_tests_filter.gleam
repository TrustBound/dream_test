import dream_test/reporters/bdd
import dream_test/runner.{
  allow_no_tests, exit_on_failure, filter_tests, results_reporters, run,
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
  |> filter_tests(only_smoke)
  |> results_reporters([bdd.new()])
  |> exit_on_failure()
  |> run()
}

/// A filter with a typo in its tag: it keeps no test.
pub fn only_smoek(info: TestInfo) -> Bool {
  contains(info.tags, "smoek")
}

pub fn main_with_typo() {
  runner.new([tests()])
  |> filter_tests(only_smoek)
  |> results_reporters([bdd.new()])
  |> exit_on_failure()
  |> run()
}

/// A filter for the migration tests. The cart suite has none, and this
/// runner allows a run with no test.
pub fn only_migrations(info: TestInfo) -> Bool {
  contains(info.tags, "migration")
}

pub fn main_allowing_no_tests() {
  runner.new([tests()])
  |> filter_tests(only_migrations)
  |> results_reporters([bdd.new()])
  |> allow_no_tests()
  |> exit_on_failure()
  |> run()
}
