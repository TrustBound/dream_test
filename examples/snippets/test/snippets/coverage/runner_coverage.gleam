import dream_test/coverage.{show_missing, shows_missing}
import dream_test/matchers.{be_true, or_fail_with, should}
import dream_test/reporters/bdd
import dream_test/runner.{exit_on_failure, results_reporters, run}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("Coverage with the runner", [
    it("shows the missing lines", fn() {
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
  |> runner.coverage(coverage_config())
  |> exit_on_failure()
  |> run()
}
