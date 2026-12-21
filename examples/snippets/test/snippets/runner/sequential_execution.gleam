import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_default_timeout_ms, set_exit_on_failure, set_max_concurrency,
  set_progress_reporter, set_results_reporters,
}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("Sequential tests", [
    it("first test", fn() {
      // When tests share external resources, run them sequentially

      // Act
      let actual_value = 1 + 1

      // Assert
      actual_value
      |> should
      |> match_equal(2)
      |> require_match("Math works")
    }),
    it("second test", fn() {
      // Act
      let actual_value = 2 + 2

      // Assert
      actual_value
      |> should
      |> match_equal(4)
      |> require_match("Math still works")
    }),
  ])
}

pub fn main() {
  // Sequential execution for tests with shared state
  runner.new([tests()])
  |> set_max_concurrency(1)
  |> set_default_timeout_ms(30_000)
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}
