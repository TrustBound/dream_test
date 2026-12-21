import dream_test/coverage
import dream_test/matchers.{succeed}
import dream_test/reporters/bdd
import dream_test/runner.{
  load_coverage_settings, run, set_exit_on_failure, set_results_reporters,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}

pub fn tests() -> TestSuite {
  describe("Example", [
    it("works", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn main() -> RunReport {
  runner.new([tests()])
  |> set_results_reporters([bdd.new()])
  |> load_coverage_settings(coverage.new())
  |> set_exit_on_failure()
  |> run()
}
