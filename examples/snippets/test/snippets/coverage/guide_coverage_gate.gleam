import dream_test/coverage.{
  set_minimum_percent, set_show_missing, set_source_directory,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd
import dream_test/runner.{run, set_exit_on_failure, set_results_reporters}
import dream_test/unit.{describe, it}
import gleam/option.{Some}
import snippets/coverage/guide_coverage_first

pub fn main() {
  runner.new([guide_coverage_first.tests()])
  |> set_results_reporters([bdd.new()])
  |> runner.coverage(coverage_config())
  |> set_exit_on_failure()
  |> run()
}

pub fn tests() {
  describe("The coverage gate", [
    it("sets a minimum of 90%", fn() {
      // Act
      let minimum = coverage.minimum(coverage_config())

      // Assert
      minimum
      |> should
      |> match_equal(Some(90.0))
      |> require_match("the minimum should be 90.0")
    }),
  ])
}

fn coverage_config() {
  coverage.new()
  |> set_source_directory("src/app")
  |> set_show_missing()
  |> set_minimum_percent(90.0)
}
