import dream_test/matchers.{succeed}
import dream_test/reporters/json
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}

pub fn tests() -> TestSuite {
  describe("JSON Reporter", [
    it("outputs JSON format", fn() {
      // The json reporter prints machine-readable JSON at the end of the run.
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
    it("includes test metadata", fn() {
      // JSON output includes name, full_name, status, duration, tags
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn main() -> RunReport {
  runner.new([tests()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([json.new()])
  |> set_exit_on_failure()
  |> run()
}
