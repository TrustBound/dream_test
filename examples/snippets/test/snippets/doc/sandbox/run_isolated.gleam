import dream_test/matchers.{match_equal, require_match, should}
import dream_test/sandbox.{
  SandboxCompleted, SandboxConfig, SandboxCrashed, SandboxTimedOut, run_isolated,
}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}

pub fn tests() -> TestSuite {
  describe("Sandboxing", [
    it("run_isolated returns SandboxCompleted(value) on success", fn() {
      // Arrange
      let config = SandboxConfig(timeout_ms: 100, show_crash_reports: False)

      // Act
      let result = run_isolated(config, double, 61)

      // Assert
      result
      |> should
      |> match_equal(SandboxCompleted(122))
      |> require_match("expected SandboxCompleted(122)")
    }),

    it(
      "run_isolated returns SandboxTimedOut when the function is too slow",
      fn() {
        // Arrange
        let config = SandboxConfig(timeout_ms: 10, show_crash_reports: False)

        // Act
        let result = run_isolated(config, loop_forever, Nil)

        // Assert
        result
        |> should
        |> match_equal(SandboxTimedOut)
        |> require_match("expected SandboxTimedOut")
      },
    ),

    it("run_isolated returns SandboxCrashed when the function panics", fn() {
      // Arrange
      let config = SandboxConfig(timeout_ms: 100, show_crash_reports: False)
      let result = run_isolated(config, crash, "boom")

      // Act
      let did_crash = case result {
        SandboxCrashed(_) -> True
        _ -> False
      }

      // Assert
      did_crash
      |> should
      |> match_equal(True)
      |> require_match("expected SandboxCrashed(...)")
    }),
  ])
}

fn double(number: Int) -> Int {
  number * 2
}

fn loop_forever(_input: Nil) -> Nil {
  loop_forever(Nil)
}

fn crash(message: String) -> Int {
  panic as message
}
