import dream_test/context
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import dream_test/unit_context.{before_each, describe, group, it}

pub type Context {
  Context(counter: Int)
}

pub fn tests() {
  describe("Context-aware suite", context.value(Context(counter: 0)), [
    before_each(increment_counter),
    it("receives the updated context", fn(context: Context) {
      // Act
      let actual_value = context.counter

      // Assert
      actual_value
      |> should
      |> match_equal(1)
      |> require_match("expected counter to be 1 after before_each")
    }),
    // A hook applies to every test of its group, wherever it is in the
    // list. To add a hook for some tests only, put them in a nested group.
    group("with a second hook", [
      before_each(increment_counter),
      it("sees both hooks", fn(context: Context) {
        // Act
        let actual_value = context.counter

        // Assert
        actual_value
        |> should
        |> match_equal(2)
        |> require_match("expected counter to be 2 after two before_each hooks")
      }),
    ]),
  ])
}

pub fn main() {
  runner.new([tests()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}

fn increment_counter(context: Context) {
  Ok(Context(counter: context.counter + 1))
}
