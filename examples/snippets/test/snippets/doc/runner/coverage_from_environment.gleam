import dream_test/coverage
import dream_test/matchers.{succeed}
import dream_test/reporters/bdd
import dream_test/runner.{
  coverage_from_environment, exit_on_failure, results_reporters, run,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}

pub fn tests() -> TestSuite {
  describe("Example", [
    it("works", fn() { Ok(succeed()) }),
  ])
}

pub fn main() -> RunReport {
  runner.new([tests()])
  |> results_reporters([bdd.new()])
  |> coverage_from_environment(coverage.new())
  |> exit_on_failure()
  |> run()
}
