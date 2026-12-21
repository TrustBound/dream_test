import dream_test/coverage.{
  is_showing_excluded, omit_with_reason, set_json_path, set_minimum_percent,
  set_show_excluded, set_show_missing, set_source_directory,
}
import dream_test/matchers.{match_true, require_match, should}
import dream_test/reporters/bdd
import dream_test/runner.{run, set_exit_on_failure, set_results_reporters}
import dream_test/unit.{describe, it}
import snippets/coverage/guide_coverage_first

pub fn main() {
  runner.new([guide_coverage_first.tests()])
  |> set_results_reporters([bdd.new()])
  |> runner.coverage(coverage_config())
  |> set_exit_on_failure()
  |> run()
}

pub fn tests() {
  describe("The coverage gate with exclusions", [
    it("shows the excluded files", fn() {
      // Act
      let shows_excluded = is_showing_excluded(coverage_config())

      // Assert
      shows_excluded
      |> should
      |> match_true()
      |> require_match("show_excluded should be on")
    }),
  ])
}

fn coverage_config() {
  coverage.new()
  |> set_source_directory("src/app")
  |> set_show_missing()
  |> set_minimum_percent(90.0)
  |> omit_with_reason("src/app/generated/**", "generated code")
  |> omit_with_reason("src/app/internal/**", "debug helpers")
  |> set_show_excluded()
  |> set_json_path("build/coverage/guide_coverage.json")
}
