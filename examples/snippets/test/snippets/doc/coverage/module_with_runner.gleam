import dream_test/coverage.{set_minimum_percent, set_show_missing}
import dream_test/reporters/bdd
import dream_test/runner.{run, set_exit_on_failure, set_results_reporters}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe}

pub fn main() -> RunReport {
  runner.new([tests()])
  |> set_results_reporters([bdd.new()])
  |> runner.coverage(
    coverage.new()
    |> set_show_missing()
    |> set_minimum_percent(80.0),
  )
  |> set_exit_on_failure()
  |> run()
}

fn tests() -> TestSuite {
  describe("app", [])
}
