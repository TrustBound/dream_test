import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import dream_test/unit.{describe, it, skip}
import snippets.{add}

pub fn tests() {
  describe("Skipping tests", [
    it("runs normally", fn() {
      // Act
      let actual_value = add(2, 3)

      // Assert
      actual_value
      |> should
      |> match_equal(5)
      |> require_match("2 + 3 should equal 5")
    }),
    skip("not implemented yet", fn() {
      // This test is skipped - the body is preserved but not executed

      // Act
      let actual_value = add(100, 200)

      // Assert
      actual_value
      |> should
      |> match_equal(300)
      |> require_match("Should add large numbers")
    }),
    it("also runs normally", fn() {
      // Act
      let actual_value = add(0, 0)

      // Assert
      actual_value
      |> should
      |> match_equal(0)
      |> require_match("0 + 0 should equal 0")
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
