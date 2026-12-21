import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/parallel.{ParallelConfig}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  add_suites, add_suites_with_config, run, set_exit_on_failure,
  set_progress_reporter, set_results_reporters,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}

pub fn tests() -> TestSuite {
  describe("Example", [
    it("works", fn() {
      // Act
      let actual_value = 1 + 1

      // Assert
      actual_value
      |> should
      |> match_equal(2)
      |> require_match("math should work")
    }),
  ])
}

pub fn database_tests() -> TestSuite {
  describe("Database", [
    it("connects", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn main() -> RunReport {
  let database_config =
    ParallelConfig(max_concurrency: 1, default_timeout_ms: 60_000)

  runner.new([])
  |> add_suites([tests()])
  |> add_suites_with_config(database_config, [database_tests()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}
