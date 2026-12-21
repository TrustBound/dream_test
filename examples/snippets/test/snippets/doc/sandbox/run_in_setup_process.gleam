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
    it("run_in_setup_process returns the value of the function", fn() {
      // Act
      let actual_value =
        run_in_setup_process(None, 100, double, 21)
        |> value

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(42))
      |> require_match("expected Ok(42)")
    }),
  ])
}

fn double(number: Int) -> Int {
  number * 2
}

fn value(result: SetupProcessResult(Int, Int)) -> Result(Int, Nil) {
  case result {
    SetupProcessReturned(setup_process: setup_process, value: value) -> {
      stop_setup_process(setup_process)
      Ok(value)
    }
    _ -> Error(Nil)
  }
}
