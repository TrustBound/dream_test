import command_line
import dream_test/coverage.{set_minimum_percent, set_show_missing}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  set_default_timeout_ms, set_exit_on_failure, set_progress_reporter,
  set_results_reporters,
}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import dream_test/vm.{type VmOutcome, Halted, arguments, format_error}
import gleam/result.{map_error, try}

// `new` and `run` are in more than one of these modules, so they stay
// qualified. `runner.coverage` has the name of the `coverage` module.
pub fn main() {
  runner.new([tests()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_default_timeout_ms(30_000)
  |> runner.coverage(
    coverage.new()
    |> set_show_missing()
    |> set_minimum_percent(100.0),
  )
  |> set_exit_on_failure()
  |> runner.run()
}

/// Runs in the new BEAM, which reads the arguments that `arguments` gives
/// it.
pub fn run_main(_input: Nil) -> Nil {
  command_line.main()
}

pub fn tests() -> TestSuite {
  describe("command_line", [
    it("prints a greeting", fn() {
      // Act
      use outcome <- try(run_with(["greet", "Ada"]))

      // Assert
      outcome.stdout
      |> should
      |> match_equal("Hello, Ada!\n")
      |> require_match("expected the greeting on stdout")
    }),
    it("ends with exit code 1 for an unknown command", fn() {
      // Act
      use outcome <- try(run_with(["wave"]))

      // Assert
      outcome.exit_code
      |> should
      |> match_equal(1)
      |> require_match("expected exit code 1")
    }),
    it("ends an unknown command with a halt", fn() {
      // Act
      use outcome <- try(run_with(["wave"]))

      // Assert
      outcome.ending
      |> should
      |> match_equal(Halted)
      |> require_match("expected a halt")
    }),
    it("prints the usage to stderr for an unknown command", fn() {
      // Act
      use outcome <- try(run_with(["wave"]))

      // Assert
      outcome.stderr
      |> should
      |> match_equal("usage: greet <name>\n")
      |> require_match("expected the usage on stderr")
    }),
  ])
}

fn run_with(command: List(String)) -> Result(VmOutcome, String) {
  vm.new()
  |> arguments(command)
  |> vm.run(main: run_main, input: Nil)
  |> map_error(format_error)
}
