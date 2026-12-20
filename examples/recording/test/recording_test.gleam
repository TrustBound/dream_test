import dream_test/parallel.{type ParallelConfig, ParallelConfig}
import dream_test/reporters/bdd
import dream_test/runner.{
  add_suites, add_suites_with_config, exit_on_failure, results_reporters, run,
}
import envoy.{get}
import outputs_tests.{live_tests}
import recorded_http/alerts_tests
import recorded_http/forecast_tests
import recorded_queries/tasks_tests

pub fn main() {
  runner.new([forecast_tests.tests(), alerts_tests.tests()])
  |> add_suites_with_config(one_at_a_time(), [tasks_tests.tests()])
  |> add_suites(output_checks())
  |> results_reporters([bdd.new()])
  |> exit_on_failure()
  |> run()
}

/// The task tests share one table, so they run one at a time, in order.
fn one_at_a_time() -> ParallelConfig {
  ParallelConfig(max_concurrency: 1, default_timeout_ms: 10_000)
}

/// The output checks compare the reports of a playback run with the
/// outputs that the guides show, so a record run leaves them out.
fn output_checks() {
  case get("RECORDER_MODE") {
    Ok("record") -> []
    _ -> [outputs_tests.tests(), live_tests()]
  }
}
