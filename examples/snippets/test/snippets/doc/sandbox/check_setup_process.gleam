import dream_test/matchers.{match_equal, require_match, should}
import dream_test/sandbox.{
  type SandboxError, type SetupProcess, type SetupProcessResult,
  SetupProcessReturned, run_in_setup_process, stop_setup_process,
  validate_setup_process,
}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import gleam/option.{None}
import gleam/result

pub fn tests() -> TestSuite {
  describe("Setup processes", [
    it("check_setup_process gives back a setup process that is alive", fn() {
      // Act
      let actual_value =
        run_in_setup_process(None, 100, double, 21)
        |> still_alive

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(True))
      |> require_match("expected the setup process to be alive")
    }),
  ])
}

fn double(number: Int) -> Int {
  number * 2
}

fn check_liveness(
  setup_process: SetupProcess(Int, Int),
) -> Result(Bool, SandboxError) {
  validate_setup_process(setup_process) |> result.map(fn(_) { True })
}

fn still_alive(
  result: SetupProcessResult(Int, Int),
) -> Result(Bool, SandboxError) {
  case result {
    SetupProcessReturned(setup_process: setup_process, value: _) -> {
      let alive = check_liveness(setup_process)
      stop_setup_process(setup_process)
      alive
    }
    _ -> Ok(False)
  }
}
