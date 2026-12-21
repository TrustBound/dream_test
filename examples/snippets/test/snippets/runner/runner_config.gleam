import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_default_timeout_ms, set_exit_on_failure, set_max_concurrency,
  set_progress_reporter, set_results_reporters,
}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("Runner config demo", [
    it("runs with custom config", fn() {
      // Act
      let actual_value = 1 + 1

      // Assert
      actual_value
      |> should
      |> match_equal(2)
      |> require_match("Math works")
    }),
  ])
}

pub fn main() {
  runner.new([tests()])
  |> set_max_concurrency(8)
  |> set_default_timeout_ms(10_000)
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}
