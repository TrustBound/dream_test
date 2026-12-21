import dream_test/coverage.{
  add_lcov_source, set_json_path, set_minimum_percent, set_show_missing,
}
import dream_test/coverage_child_measure.{parts_directory, parts_pattern}
import dream_test/discover.{add_path, load_suites}
import dream_test/file.{delete_files_matching}
import dream_test/reporters/bdd.{color}
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}

pub fn main() {
  // The `erl` processes of the runner tests write LCOV parts here (see
  // coverage_child_measure). Delete the parts of an earlier run first.
  let assert Ok(_) = delete_files_matching(parts_directory, ".info")

  let suites =
    discover.new()
    |> add_path("dream_test/**_test.gleam")
    |> load_suites()

  runner.new(suites)
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new() |> color()])
  |> runner.coverage(
    coverage.new()
    |> set_show_missing()
    |> set_minimum_percent(100.0)
    |> set_json_path("build/coverage/coverage.json")
    |> add_lcov_source(parts_pattern),
  )
  |> set_exit_on_failure()
  |> run()
}
