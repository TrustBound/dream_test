import dream_test/matchers.{match_empty, require_match, should}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{
  after_all, after_each, before_all, before_each, describe, it,
}

pub fn tests() -> TestSuite {
  describe("Database tests", [
    before_all(fn() {
      // Start database once for all tests
      start_database()
    }),
    before_each(fn() {
      // Begin transaction before each test
      begin_transaction()
    }),
    it("creates a record", fn() {
      // Act
      let actual_value = []

      // Assert
      actual_value
      |> should
      |> match_empty()
      |> require_match("Placeholder test")
    }),
    it("queries records", fn() {
      // Act
      let actual_value = []

      // Assert
      actual_value
      |> should
      |> match_empty()
      |> require_match("Placeholder test")
    }),
    after_each(fn() {
      // Rollback transaction after each test
      rollback_transaction()
    }),
    after_all(fn() {
      // Stop database after all tests
      stop_database()
    }),
  ])
}

pub fn main() -> RunReport {
  runner.new([tests()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}

fn start_database() -> Result(Nil, String) {
  Ok(Nil)
}

fn stop_database() -> Result(Nil, String) {
  Ok(Nil)
}

fn begin_transaction() -> Result(Nil, String) {
  Ok(Nil)
}

fn rollback_transaction() -> Result(Nil, String) {
  Ok(Nil)
}
