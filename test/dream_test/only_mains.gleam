//// Test mains for test/dream_test/only_test.gleam.
////
//// The tests call them in a new `erl` process with plain arguments, the
//// same as `gleam test -- --only "<path>"`, so they check that the runner
//// reads the real command line.

import dream_test/reporters/types.{Custom} as _
import dream_test/runner.{exit_on_failure, new, results_reporters, run}
import dream_test/types.{
  type RunReport, type TestResult, AssertionOk, full_name, report_tests,
}
import dream_test/unit.{describe, it}
import gleam/list.{map}
import gleam/string.{concat, join}

/// The Forecast suite: the Bergen test passes and the Oslo test fails.
pub fn forecast_run() -> Nil {
  let _ =
    new([forecast_tests()])
    |> results_reporters([Custom(names_of_tests)])
    |> exit_on_failure()
    |> run()
  Nil
}

fn forecast_tests() {
  describe("Forecast", [
    it("gives the forecast for Bergen", fn() { Ok(AssertionOk) }),
    it("gives the forecast for Oslo", fn() { Error("Oslo has no forecast") }),
  ])
}

/// Each test that ran, one per line.
fn names_of_tests(report: RunReport) -> String {
  report
  |> report_tests
  |> map(result_line)
  |> concat
}

fn result_line(result: TestResult) -> String {
  "ran: " <> join(full_name(result.groups, result.name), "/") <> "\n"
}
