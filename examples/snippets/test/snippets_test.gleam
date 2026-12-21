import dream_test/discover.{add_path, load_suites, tests}
import dream_test/reporters/bdd.{color}
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}

pub fn main() {
  runner.new(suites())
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new() |> color()])
  |> set_exit_on_failure()
  |> run()
}

/// The discovered suites. A module that does not load gives a failing
/// test, so a load error fails the run.
fn suites() {
  tests("snippets/**.gleam")
  |> add_path("app/**_test.gleam")
  |> load_suites()
}
