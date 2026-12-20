import dream_test/discover.{to_suites}
import dream_test/matchers.{succeed}
import dream_test/parallel.{type ParallelConfig, ParallelConfig}
import dream_test/reporters/bdd.{summary_only}
import dream_test/runner.{
  add_suites, add_suites_with_config, default_timeout_ms, exit_on_failure,
  max_concurrency, results_reporters, run,
}
import dream_test/unit.{describe, it}
import snippets/guides/writing_tests_cart

pub fn main() {
  runner.new([writing_tests_cart.tests()])
  |> add_suites(check_suites())
  |> add_suites_with_config(database_config(), [database_tests()])
  |> max_concurrency(8)
  |> default_timeout_ms(10_000)
  |> results_reporters([bdd.new() |> summary_only()])
  |> exit_on_failure()
  |> run()
}

fn check_suites() {
  discover.tests("snippets/guides/**_check.gleam")
  |> to_suites()
}

/// The database tests share one schema, so they run one at a time, and a
/// slow query gets a minute.
fn database_config() -> ParallelConfig {
  ParallelConfig(max_concurrency: 1, default_timeout_ms: 60_000)
}

fn database_tests() {
  describe("Database", [
    it("creates a user", fn() { Ok(succeed()) }),
    it("deletes a user", fn() { Ok(succeed()) }),
  ])
}
