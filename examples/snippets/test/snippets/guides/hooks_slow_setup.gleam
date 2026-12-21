import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/reporters/summary.{count}
import dream_test/runner.{new, run, set_default_timeout_ms, silent}
import dream_test/types.{type RunReport}
import dream_test/unit.{before_all, describe, it}
import gleam/erlang/process.{sleep}

/// A suite whose `before_all` hook waits longer than the timeout.
pub fn slow_setup_tests() {
  describe("Search index", [
    before_all(fn() {
      sleep(1000)
      Ok(Nil)
    }),
    it("finds a document", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn run_with_a_short_timeout() -> RunReport {
  new([slow_setup_tests()])
  |> set_default_timeout_ms(200)
  |> silent()
  |> run()
}

pub fn tests() {
  describe("A setup hook slower than the timeout", [
    it("gives SetupFailed", fn() {
      // Act
      let report = run_with_a_short_timeout()

      // Assert
      count(report).setup_failed
      |> should
      |> match_equal(1)
      |> require_match("the test should be SetupFailed")
    }),
  ])
}
