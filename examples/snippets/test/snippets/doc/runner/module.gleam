import dream_test/matchers.{be_equal, or_fail_with, should, succeed}
import dream_test/parallel.{ParallelConfig}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  add_suites, add_suites_with_config, exit_on_failure, progress_reporter,
  results_reporters, run,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}

pub fn tests() -> TestSuite {
  describe("Example", [
    it("works", fn() {
      1 + 1
      |> should
      |> be_equal(2)
      |> or_fail_with("math should work")
    }),
  ])
}

pub fn db_tests() -> TestSuite {
  describe("Database", [
    it("connects", fn() { Ok(succeed()) }),
  ])
}

pub fn main() -> RunReport {
  let db_config = ParallelConfig(max_concurrency: 1, default_timeout_ms: 60_000)

  runner.new([])
  |> add_suites([tests()])
  |> add_suites_with_config(db_config, [db_tests()])
  |> progress_reporter(progress.new())
  |> results_reporters([bdd.new()])
  |> exit_on_failure()
  |> run()
}
