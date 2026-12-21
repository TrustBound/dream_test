import dream_test/matchers.{
  match_equal, match_error, match_ok, require_match, should,
}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import dream_test/unit.{describe, it}
import snippets.{add, divide}

pub fn tests() {
  describe("Calculator", [
    it("adds two numbers", fn() {
      // Act
      let actual_value = add(2, 3)

      // Assert
      actual_value
      |> should
      |> match_equal(5)
      |> require_match("2 + 3 should equal 5")
    }),
    it("handles division", fn() {
      // Act
      let actual_value = divide(10, 2)

      // Assert
      actual_value
      |> should
      |> match_ok()
      |> match_equal(5)
      |> require_match("10 / 2 should equal 5")
    }),
    it("returns error for division by zero", fn() {
      // Act
      let actual_value = divide(1, 0)

      // Assert
      actual_value
      |> should
      |> match_error()
      |> require_match("Division by zero should error")
    }),
  ])
}

pub fn main() {
  runner.new([tests()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}
