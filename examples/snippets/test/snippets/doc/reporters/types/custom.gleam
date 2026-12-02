import dream_test/matchers.{succeed}
import dream_test/reporters/types.{Custom} as _
import dream_test/runner.{exit_on_failure, new, results_reporters, run}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport, failed}
import dream_test/unit.{describe, it}

pub fn tests() -> TestSuite {
  describe("Example", [
    it("works", fn() { Ok(succeed()) }),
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
  |> results_reporters([Custom(my_report)])
  |> exit_on_failure()
  |> run()
}
