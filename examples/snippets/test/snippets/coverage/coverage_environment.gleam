import dream_test/coverage.{is_showing_missing, set_show_missing}
import dream_test/matchers.{match_true, require_match, should}
import dream_test/reporters/bdd
import dream_test/runner.{
  load_coverage_settings, run, set_exit_on_failure, set_results_reporters,
}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("Coverage from the environment", [
    it("shows the missing lines when coverage is on", fn() {
      // Act
      let actual_value =
        coverage_config()
        |> is_showing_missing()

      // Assert
      actual_value
      |> should
      |> match_true()
      |> require_match("show_missing should be on")
    }),
  ])
}

pub fn main() {
  runner.new([tests()])
  |> set_results_reporters([bdd.new()])
  |> load_coverage_settings(coverage_config())
  |> set_exit_on_failure()
  |> run()
}

fn coverage_config() {
  coverage.new()
  |> set_show_missing()
}
