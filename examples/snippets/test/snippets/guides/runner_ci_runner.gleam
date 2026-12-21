import dream_test/discover.{load_suites}
import dream_test/matchers.{succeed}
import dream_test/parallel.{type ParallelConfig, ParallelConfig}
import dream_test/reporters/bdd.{set_summary_only}
import dream_test/runner.{
  add_suites, add_suites_with_config, run, set_default_timeout_ms,
  set_exit_on_failure, set_max_concurrency, set_results_reporters,
}
import dream_test/unit.{describe, it}
import snippets/guides/writing_tests_cart

pub fn main() {
  runner.new([writing_tests_cart.tests()])
  |> add_suites(check_suites())
  |> add_suites_with_config(database_config(), [database_tests()])
  |> set_max_concurrency(8)
  |> set_default_timeout_ms(10_000)
  |> set_results_reporters([bdd.new() |> set_summary_only()])
  |> set_exit_on_failure()
  |> run()
}

fn check_suites() {
  discover.tests("snippets/guides/**_check.gleam")
  |> load_suites()
}

/// The database tests share one schema, so they run one at a time, and a
/// slow query gets a minute.
fn database_config() -> ParallelConfig {
  ParallelConfig(max_concurrency: 1, default_timeout_ms: 60_000)
}

fn database_tests() {
  describe("Database", [
    it("creates a user", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
    it("deletes a user", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}
