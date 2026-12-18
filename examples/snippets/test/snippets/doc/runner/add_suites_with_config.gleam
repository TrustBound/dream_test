import dream_test/matchers.{succeed}
import dream_test/parallel.{ParallelConfig}
import dream_test/runner.{
  add_suites, add_suites_with_config, default_timeout_ms, max_concurrency, new,
  run,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}

pub fn unit_suite() -> TestSuite {
  describe("Unit", [
    it("adds", fn() { Ok(succeed()) }),
  ])
}

pub fn db_suite() -> TestSuite {
  describe("Database", [
    it("connects", fn() { Ok(succeed()) }),
  ])
}

pub fn run_database_suite_alone() -> RunReport {
  let db_config = ParallelConfig(max_concurrency: 1, default_timeout_ms: 60_000)

  new([])
  |> add_suites([unit_suite()])
  |> add_suites_with_config(db_config, [db_suite()])
  |> max_concurrency(50)
  |> default_timeout_ms(5000)
  |> run()
}
