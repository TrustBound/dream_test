import dream_test/context
import dream_test/matchers.{be_equal, or_fail_with, should, succeed}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  exit_on_failure, progress_reporter, results_reporters, run,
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
      Ok(succeed())
    }),
    it("normal tests still run", fn(context: Context) {
      context.counter
      |> should
      |> be_equal(0)
      |> or_fail_with("expected counter to start at 0")
    }),
  ])
}

pub fn main() -> RunReport {
  runner.new([suite()])
  |> progress_reporter(progress.new())
  |> results_reporters([bdd.new()])
  |> exit_on_failure()
  |> run()
}
