//// A test runner whose discovery pattern names a folder that does not
//// exist. The getting started guide shows the report of its run.

import dream_test/discover.{tests, to_suites}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  exit_on_failure, progress_reporter, results_reporters, run,
}

pub fn main() {
  runner.new(suites())
  |> progress_reporter(progress.new())
  |> results_reporters([bdd.new()])
  |> exit_on_failure()
  |> run()
}

/// The suites of every test module under `test/snippets/units/`, a folder
/// that does not exist.
pub fn suites() {
  tests("snippets/units/**.gleam")
  |> to_suites()
}
