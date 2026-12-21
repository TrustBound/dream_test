//// Test mains for test/dream_test/selection_test.gleam.
////
//// The tests call them in a new `erl` process with plain arguments, the
//// same as `gleam test -- --only "<path>"`, so they check that the runner
//// reads the real command line.

import dream_test/reporters/types.{Custom} as _
import dream_test/runner.{new, run, set_exit_on_failure, set_results_reporters}
import dream_test/types.{
  type RunReport, type TestResult, AssertionOk, get_full_name, get_tests,
}
import dream_test/unit.{describe, it}
import gleam/list.{map}
import gleam/string.{concat, join}

/// The Forecast suite: the Bergen test passes and the Oslo test fails.
pub fn forecast_run() -> Nil {
  let _ =
    new([forecast_tests()])
    |> set_results_reporters([Custom(names_of_tests)])
    |> set_exit_on_failure()
    |> run()
  Nil
}

fn forecast_tests() {
  describe("Forecast", [
    it("gives the forecast for Bergen", fn() {
      // Act
      let outcome = AssertionOk

      // Assert
      Ok(outcome)
    }),
    it("gives the forecast for Oslo", fn() {
      // Act
      let failure = "Oslo has no forecast"

      // Assert
      Error(failure)
    }),
  ])
}

/// Each test that ran, one per line.
fn names_of_tests(report: RunReport) -> String {
  report
  |> get_tests
  |> map(result_line)
  |> concat
}

fn result_line(result: TestResult) -> String {
  "ran: " <> join(get_full_name(result.groups, result.name), "/") <> "\n"
}
