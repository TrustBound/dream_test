import dream_test/coverage.{json_path, merge_lcov, minimum_percent, show_missing}
import dream_test/coverage_child_measure.{parts_directory, parts_pattern}
import dream_test/discover.{from_path, to_suites}
import dream_test/file.{delete_files_matching}
import dream_test/reporters/bdd.{color}
import dream_test/reporters/progress
import dream_test/runner.{
  exit_on_failure, progress_reporter, results_reporters, run,
}

pub fn main() {
  // The `erl` processes of the runner tests write LCOV parts here (see
  // coverage_child_measure). Delete the parts of an earlier run first.
  let assert Ok(_) = delete_files_matching(parts_directory, ".info")

  let suites =
    discover.new()
    |> from_path("dream_test/**_test.gleam")
    |> to_suites()

  runner.new(suites)
  |> progress_reporter(progress.new())
  |> results_reporters([bdd.new() |> color()])
  |> runner.coverage(
    coverage.new()
    |> show_missing()
    |> minimum_percent(100.0)
    |> json_path("build/coverage/coverage.json")
    |> merge_lcov(parts_pattern),
  )
  |> exit_on_failure()
  |> run()
}
