import dream_test/coverage.{
  exclude_with_reason, json_path, minimum_percent, show_excluded, show_missing,
  source_directory,
}
import dream_test/matchers.{be_true, or_fail_with, should}
import dream_test/reporters/bdd
import dream_test/runner.{exit_on_failure, results_reporters, run}
import dream_test/unit.{describe, it}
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
  |> exclude_with_reason("src/app/generated/**", "generated code")
  |> exclude_with_reason("src/app/internal/**", "debug helpers")
  |> show_excluded()
  |> json_path("build/coverage/guide_coverage.json")
}

pub fn tests() {
  describe("The coverage gate with exclusions", [
    it("shows the excluded files", fn() {
      // Act
      let shows_excluded = coverage.shows_excluded(coverage_config())

      // Assert
      shows_excluded
      |> should
      |> be_true()
      |> or_fail_with("show_excluded should be on")
    }),
  ])
}
