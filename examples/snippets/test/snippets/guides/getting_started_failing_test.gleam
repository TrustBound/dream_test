//// The first test file of the getting started guide, with one more test
//// that fails. The guide shows the new test, and the report and the exit
//// status of `main`. The failing suite is `failing_tests`, so test
//// discovery runs only `tests`, which checks that the suite fails.

import dream_test/matchers.{
  match_equal, match_ok, match_true, require_match, should,
}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters, silent,
}
import dream_test/types.{failed}
import dream_test/unit.{describe, it}
import snippets.{add, divide}

pub fn failing_tests() {
  describe("Calculator", [
    it("adds two numbers", fn() {
      // Act
      let actual_value = add(2, 3)

      // Assert
      actual_value
      |> should
      |> match_equal(5)
      |> require_match("2 + 3 should be 5")
    }),
    it("divides two numbers", fn() {
      // Act
      let actual_value = divide(10, 2)

      // Assert
      actual_value
      |> should
      |> match_ok()
      |> match_equal(5)
      |> require_match("10 / 2 should be 5")
    }),
    it("rounds a division up", fn() {
      // Act
      let actual_value = divide(7, 2)

      // Assert
      actual_value
      |> should
      |> match_ok()
      |> match_equal(4)
      |> require_match("7 / 2 should round up to 4")
    }),
  ])
}

pub fn main() {
  runner.new([failing_tests()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}

pub fn tests() {
  describe("The failing calculator suite", [
    it("fails the run", fn() {
      // Act
      let report =
        runner.new([failing_tests()])
        |> silent()
        |> run()

      // Assert
      failed(report)
      |> should
      |> match_true()
      |> require_match("the rounding test should fail the run")
    }),
  ])
}
