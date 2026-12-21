import dream_test/matchers.{succeed}
import dream_test/parallel.{ParallelConfig}
import dream_test/runner.{
  add_suites, add_suites_with_config, new, run, set_default_timeout_ms,
  set_max_concurrency,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}

pub fn unit_suite() -> TestSuite {
  describe("Unit", [
    it("adds", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn database_suite() -> TestSuite {
  describe("Database", [
    it("connects", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn run_database_suite_alone() -> RunReport {
  let database_config =
    ParallelConfig(max_concurrency: 1, default_timeout_ms: 60_000)

  new([])
  |> add_suites([unit_suite()])
  |> add_suites_with_config(database_config, [database_suite()])
  |> set_max_concurrency(50)
  |> set_default_timeout_ms(5000)
  |> run()
}
