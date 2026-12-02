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

/// The suites of every test module under `test/snippets/guides/` whose
/// name ends in `_check`.
pub fn suites() {
  tests("snippets/guides/**_check.gleam")
  |> to_suites()
}
