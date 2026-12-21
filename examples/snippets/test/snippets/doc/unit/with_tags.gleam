import dream_test/matchers.{succeed}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it, with_tags}

pub fn tests() -> TestSuite {
  describe("Tagged tests", [
    it("fast", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    })
      |> with_tags(["unit", "fast"]),
    it("slow", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    })
      |> with_tags(["integration", "slow"]),
  ])
}

pub fn main() -> RunReport {
  runner.new([tests()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}
