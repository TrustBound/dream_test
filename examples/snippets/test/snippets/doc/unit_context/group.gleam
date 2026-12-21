import dream_test/context
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit_context.{before_each, describe, group, it}

pub type Context {
  Context(counter: Int)
}

pub fn suite() -> TestSuite {
  describe("Context-aware grouping", context.value(Context(counter: 0)), [
    // This outer hook applies everywhere under this describe, including groups.
    before_each(increment_counter),
    group("inner group", [
      // This hook only applies to tests inside this group.
      before_each(increment_counter),
      it("sees both outer + inner hooks", fn(context: Context) {
        // Act
        let actual_value = context.counter

        // Assert
        actual_value
        |> should
        |> match_equal(2)
        |> require_match("expected counter to be 2 (outer + inner before_each)")
      }),
    ]),
    it("sees only outer hook", fn(context: Context) {
      // Act
      let actual_value = context.counter

      // Assert
      actual_value
      |> should
      |> match_equal(1)
      |> require_match("expected counter to be 1 (outer before_each only)")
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

fn increment_counter(context: Context) -> Result(Context, String) {
  Ok(Context(counter: context.counter + 1))
}
