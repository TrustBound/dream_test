import dream_test/discover.{add_path, load_suites}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import dream_test/types.{type RunReport}

pub fn main() -> RunReport {
  let suites =
    discover.new()
    |> add_path("snippets/unit/**.gleam")
    |> load_suites()

  runner.new(suites)
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}
