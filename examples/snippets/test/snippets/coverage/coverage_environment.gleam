import dream_test/coverage.{show_missing, shows_missing}
import dream_test/matchers.{be_true, or_fail_with, should}
import dream_test/reporters/bdd
import dream_test/runner.{
  coverage_from_environment, exit_on_failure, results_reporters, run,
}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("Coverage from the environment", [
    it("shows the missing lines when coverage is on", fn() {
      coverage_config()
      |> shows_missing()
      |> should
      |> be_true()
      |> or_fail_with("show_missing should be on")
    }),
  ])
}

fn coverage_config() {
  coverage.new()
  |> show_missing()
}

pub fn main() {
  runner.new([tests()])
  |> results_reporters([bdd.new()])
  |> coverage_from_environment(coverage_config())
  |> exit_on_failure()
  |> run()
}
