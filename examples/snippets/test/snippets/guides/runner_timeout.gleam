import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/reporters/summary.{count}
import dream_test/runner.{new, run, set_default_timeout_ms, silent}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}
import gleam/erlang/process.{sleep}

/// A suite with a test that hangs, as a call to a server that never
/// answers does.
pub fn search_tests() {
  describe("Search", [
    it("answers fast", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
    it("waits for an index that never comes", fn() {
      // Act
      sleep(1000)

      // Assert
      Ok(succeed())
    }),
  ])
}

pub fn run_with_a_short_timeout() -> RunReport {
  new([search_tests()])
  |> set_default_timeout_ms(200)
  |> silent()
  |> run()
}

pub fn tests() {
  describe("A test slower than the timeout", [
    it("is TimedOut", fn() {
      // Act
      let report = run_with_a_short_timeout()

      // Assert
      count(report).timed_out
      |> should
      |> match_equal(1)
      |> require_match("the hanging test should time out")
    }),
  ])
}
