//// A test runner whose discovery pattern names a folder that does not
//// exist. The getting started guide shows the report of its run.

import dream_test/discover.{load_suites, tests}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}

pub fn main() {
  runner.new(suites())
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}

/// The suites of every test module under `test/snippets/units/`, a folder
/// that does not exist.
pub fn suites() {
  tests("snippets/units/**.gleam")
  |> load_suites()
}
