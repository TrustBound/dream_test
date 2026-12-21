import dream_test/discover.{load_suite, tests}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import dream_test/types.{type RunReport}

pub fn main() -> RunReport {
  let suite =
    tests("snippets/unit/**.gleam")
    |> load_suite("discovered tests")

  runner.new([suite])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}
