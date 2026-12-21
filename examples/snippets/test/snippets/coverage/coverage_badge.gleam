import dream_test/coverage.{minimum, set_json_path, set_minimum_percent}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd
import dream_test/runner.{run, set_exit_on_failure, set_results_reporters}
import dream_test/unit.{describe, it}
import gleam/option.{Some}

pub fn tests() {
  describe("Coverage badge", [
    it("uses the minimum that sets the badge colour", fn() {
      // Act
      let actual_value =
        coverage_config()
        |> minimum()

      // Assert
      actual_value
      |> should
      |> match_equal(Some(80.0))
      |> require_match("the minimum should be 80.0")
    }),
  ])
}

pub fn main() {
  runner.new([tests()])
  |> set_results_reporters([bdd.new()])
  |> runner.coverage(coverage_config())
  |> set_exit_on_failure()
  |> run()
}

fn coverage_config() {
  coverage.new()
  |> set_json_path("build/coverage/coverage.json")
  |> set_minimum_percent(80.0)
}
