import dream_test/internal/sandbox.{
  type SetupProcess, type SetupProcessResult, SetupProcessReturned,
  check_setup_process, run_in_setup_process, stop_setup_process,
}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import gleam/option.{None}

fn double(number: Int) -> Int {
  number * 2
}

fn is_alive(setup_process: SetupProcess(Int, Int)) -> Bool {
  case check_setup_process(setup_process) {
    Ok(_setup_process) -> True
    Error(_reason) -> False
  }
}

fn still_alive(result: SetupProcessResult(Int, Int)) -> Bool {
  case result {
    SetupProcessReturned(setup_process: setup_process, value: _) -> {
      let alive = is_alive(setup_process)
      stop_setup_process(setup_process)
      alive
    }
    _ -> False
  }
}

pub fn tests() -> TestSuite {
  describe("Setup processes", [
    it("check_setup_process gives back a setup process that is alive", fn() {
      run_in_setup_process(None, 100, double, 21)
      |> still_alive
      |> should
      |> be_equal(True)
      |> or_fail_with("expected the setup process to be alive")
    }),
  ])
}
