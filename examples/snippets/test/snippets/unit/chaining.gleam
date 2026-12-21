import dream_test/matchers.{
  match_equal, match_ok, match_some, require_match, should,
}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import dream_test/unit.{describe, it}
import gleam/option.{Some}

pub fn tests() {
  describe("Chaining matchers", [
    // Unwrap Some, then check the value
    it("unwraps Option", fn() {
      // Act
      let actual_value = Some(42)

      // Assert
      actual_value
      |> should
      |> match_some()
      |> match_equal(42)
      |> require_match("Should contain 42")
    }),
    // Unwrap Ok, then check the value
    it("unwraps Result", fn() {
      // Act
      let actual_value = Ok("success")

      // Assert
      actual_value
      |> should
      |> match_ok()
      |> match_equal("success")
      |> require_match("Should be Ok with 'success'")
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
