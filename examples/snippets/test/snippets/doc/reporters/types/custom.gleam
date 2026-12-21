import dream_test/matchers.{succeed}
import dream_test/reporters/types.{Custom} as _
import dream_test/runner.{new, run, set_exit_on_failure, set_results_reporters}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport, failed}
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

pub fn my_report(report: RunReport) -> String {
  case failed(report) {
    True -> "My report: failed\n"
    False -> "My report: passed\n"
  }
}

pub fn main() -> RunReport {
  new([tests()])
  |> set_results_reporters([Custom(my_report)])
  |> set_exit_on_failure()
  |> run()
}
