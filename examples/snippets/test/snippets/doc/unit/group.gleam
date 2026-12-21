import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, group, it}

pub fn tests() -> TestSuite {
  describe("Calculator", [
    group("addition", [
      it("adds small numbers", fn() {
        // Act
        let actual_value = 2 + 3

        // Assert
        actual_value
        |> should
        |> match_equal(5)
        |> require_match("2 + 3 should equal 5")
      }),
      it("adds negative numbers", fn() {
        // Act
        let actual_value = -2 + -3

        // Assert
        actual_value
        |> should
        |> match_equal(-5)
        |> require_match("-2 + -3 should equal -5")
      }),
    ]),
    group("division", [
      it("integer division rounds toward zero", fn() {
        // Act
        let actual_value = 7 / 2

        // Assert
        actual_value
        |> should
        |> match_equal(3)
        |> require_match("7 / 2 should equal 3")
      }),
    ]),
  ])
}

pub fn main() -> RunReport {
  runner.new([tests()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}
