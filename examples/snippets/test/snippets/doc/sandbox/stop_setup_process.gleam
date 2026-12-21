import dream_test/matchers.{match_equal, require_match, should}
import dream_test/sandbox.{
  type SetupProcessResult, SetupProcessReturned, run_in_setup_process,
  stop_setup_process,
}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import gleam/option.{None}

pub fn tests() -> TestSuite {
  describe("Setup processes", [
    it("stop_setup_process stops a setup process", fn() {
      // Act
      let actual_value =
        run_in_setup_process(None, 100, double, 21)
        |> stop

      // Assert
      actual_value
      |> should
      |> match_equal(True)
      |> require_match("expected the setup process to stop")
    }),
  ])
}

fn double(number: Int) -> Int {
  number * 2
}

fn stop(result: SetupProcessResult(Int, Int)) -> Bool {
  case result {
    SetupProcessReturned(setup_process: setup_process, value: _) -> {
      stop_setup_process(setup_process)
      True
    }
    _ -> False
  }
}
