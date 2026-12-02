import dream_test/coverage.{minimum_percent, show_missing, source_directory}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/reporters/bdd
import dream_test/runner.{exit_on_failure, results_reporters, run}
import dream_test/unit.{describe, it}
import gleam/option.{Some}
import snippets/coverage/guide_coverage_first

pub fn main() {
  runner.new([guide_coverage_first.tests()])
  |> results_reporters([bdd.new()])
  |> runner.coverage(coverage_config())
  |> exit_on_failure()
  |> run()
}

fn coverage_config() {
  coverage.new()
  |> source_directory("src/app")
  |> show_missing()
  |> minimum_percent(90.0)
}

pub fn tests() {
  describe("The coverage gate", [
    it("sets a minimum of 90%", fn() {
      // Act
      let minimum = coverage.minimum(coverage_config())

      // Assert
      minimum
      |> should
      |> be_equal(Some(90.0))
      |> or_fail_with("the minimum should be 90.0")
    }),
  ])
}
