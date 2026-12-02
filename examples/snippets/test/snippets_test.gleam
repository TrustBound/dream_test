import dream_test/discover.{tests, to_suites}
import dream_test/reporters/bdd.{color}
import dream_test/reporters/progress
import dream_test/runner.{
  exit_on_failure, progress_reporter, results_reporters, run,
}

/// The discovered suites. A module that does not load gives a failing
/// test, so a load error fails the run.
fn suites() {
  tests("snippets/**.gleam")
  |> to_suites()
}

pub fn main() {
  runner.new(suites())
  |> progress_reporter(progress.new())
  |> results_reporters([bdd.new() |> color()])
  |> exit_on_failure()
  |> run()
}
