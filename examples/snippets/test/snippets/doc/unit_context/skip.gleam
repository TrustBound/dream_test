import dream_test/context
import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit_context.{describe, it, skip}

pub type Context {
  Context(counter: Int)
}

pub fn suite() -> TestSuite {
  describe("Skipping context-aware tests", context.value(Context(counter: 0)), [
    skip("this test is skipped", fn(_context: Context) {
      // This would pass if it ran, but Dream Test will mark it skipped.
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
    it("normal tests still run", fn(context: Context) {
      // Act
      let actual_value = context.counter

      // Assert
      actual_value
      |> should
      |> match_equal(0)
      |> require_match("expected counter to start at 0")
    }),
  ])
}

pub fn main() -> RunReport {
  runner.new([suite()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}
