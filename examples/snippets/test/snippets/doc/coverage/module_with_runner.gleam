import dream_test/coverage.{minimum_percent, show_missing}
import dream_test/reporters/bdd
import dream_test/runner.{exit_on_failure, results_reporters, run}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe}

pub fn main() -> RunReport {
  runner.new([tests()])
  |> results_reporters([bdd.new()])
  |> runner.coverage(
    coverage.new()
    |> show_missing()
    |> minimum_percent(80.0),
  )
  |> exit_on_failure()
  |> run()
}

fn tests() -> TestSuite {
  describe("app", [])
}
