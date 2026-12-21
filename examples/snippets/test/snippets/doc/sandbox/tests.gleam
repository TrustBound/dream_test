import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{new, run, silent}
import dream_test/sandbox.{SandboxConfig}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type Status, Passed, get_full_name, get_tests}
import dream_test/unit.{describe, it}
import gleam/list.{map}
import snippets/doc/sandbox/check_setup_process as check_setup_process_example
import snippets/doc/sandbox/default_config.{config_for_most_tests}
import snippets/doc/sandbox/format_exit_reason as format_exit_reason_example
import snippets/doc/sandbox/kill_and_wait as kill_and_wait_example
import snippets/doc/sandbox/run_catching as run_catching_example
import snippets/doc/sandbox/run_in_setup_process as run_in_setup_process_example
import snippets/doc/sandbox/run_isolated as run_isolated_example
import snippets/doc/sandbox/sandbox_config.{one_second_config}
import snippets/doc/sandbox/stop_setup_process as stop_setup_process_example
import snippets/doc/sandbox/with_crash_reports.{debugging_config}

pub fn tests() -> TestSuite {
  describe("Doc examples: sandbox", [
    it("config_for_most_tests gives a 5 second timeout", fn() {
      // Act
      let config = config_for_most_tests()

      // Assert
      config
      |> should
      |> match_equal(SandboxConfig(timeout_ms: 5000, show_crash_reports: False))
      |> require_match("expected 5000 ms and no crash reports")
    }),
    it("run_isolated.tests passes all three tests", fn() {
      // Act
      let result = statuses(run_isolated_example.tests())

      // Assert
      result
      |> should
      |> match_equal([
        #(
          [
            "Sandboxing",
            "run_isolated returns SandboxCompleted(value) on success",
          ],
          Passed,
        ),
        #(
          [
            "Sandboxing",
            "run_isolated returns SandboxTimedOut when the function is too slow",
          ],
          Passed,
        ),
        #(
          [
            "Sandboxing",
            "run_isolated returns SandboxCrashed when the function panics",
          ],
          Passed,
        ),
      ])
      |> require_match("expected the three sandbox tests to pass")
    }),
    it("sandbox_config.one_second_config gives a one second timeout", fn() {
      // Act
      let result = one_second_config()

      // Assert
      result
      |> should
      |> match_equal(SandboxConfig(timeout_ms: 1000, show_crash_reports: False))
      |> require_match("expected a one second timeout and no crash reports")
    }),
    it("with_crash_reports.debugging_config shows crash reports", fn() {
      // Act
      let result = debugging_config()

      // Assert
      result
      |> should
      |> match_equal(SandboxConfig(timeout_ms: 5000, show_crash_reports: True))
      |> require_match("expected the default timeout with crash reports")
    }),
    it("run_catching.tests passes", fn() {
      // Act
      let result = statuses(run_catching_example.tests())

      // Assert
      result
      |> should
      |> match_equal([
        #(
          ["run_catching", "returns the value of a function that returns"],
          Passed,
        ),
      ])
      |> require_match("expected the run_catching test to pass")
    }),
    it("format_exit_reason.tests passes", fn() {
      // Act
      let result = statuses(format_exit_reason_example.tests())

      // Assert
      result
      |> should
      |> match_equal([
        #(
          [
            "Exit reasons",
            "format_exit_reason shows an abnormal reason as Gleam text",
          ],
          Passed,
        ),
      ])
      |> require_match("expected the exit reason test to pass")
    }),
    it("kill_and_wait.tests passes", fn() {
      // Act
      let result = statuses(kill_and_wait_example.tests())

      // Assert
      result
      |> should
      |> match_equal([
        #(["kill_and_wait", "returns when the process is gone"], Passed),
      ])
      |> require_match("expected the kill_and_wait test to pass")
    }),
    it("run_in_setup_process.tests passes", fn() {
      // Act
      let result = statuses(run_in_setup_process_example.tests())

      // Assert
      result
      |> should
      |> match_equal([
        #(
          [
            "Setup processes",
            "run_in_setup_process returns the value of the function",
          ],
          Passed,
        ),
      ])
      |> require_match("expected the run_in_setup_process test to pass")
    }),
    it("check_setup_process.tests passes", fn() {
      // Act
      let result = statuses(check_setup_process_example.tests())

      // Assert
      result
      |> should
      |> match_equal([
        #(
          [
            "Setup processes",
            "check_setup_process gives back a setup process that is alive",
          ],
          Passed,
        ),
      ])
      |> require_match("expected the check_setup_process test to pass")
    }),
    it("stop_setup_process.tests passes", fn() {
      // Act
      let result = statuses(stop_setup_process_example.tests())

      // Assert
      result
      |> should
      |> match_equal([
        #(
          ["Setup processes", "stop_setup_process stops a setup process"],
          Passed,
        ),
      ])
      |> require_match("expected the stop_setup_process test to pass")
    }),
  ])
}

fn statuses(suite: TestSuite) -> List(#(List(String), Status)) {
  new([suite])
  |> silent()
  |> run()
  |> get_tests
  |> map(fn(result) {
    #(get_full_name(result.groups, result.name), result.status)
  })
}
