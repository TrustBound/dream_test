import command_line
import dream_test/coverage.{minimum_percent, show_missing}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  default_timeout_ms, exit_on_failure, progress_reporter, results_reporters,
}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import dream_test/vm.{type VmOutcome, Halted, arguments, format_error}
import gleam/result.{map_error, try}

// `new` and `run` are in more than one of these modules, so they stay
// qualified. `runner.coverage` has the name of the `coverage` module.
pub fn main() {
  runner.new([tests()])
  |> progress_reporter(progress.new())
  |> results_reporters([bdd.new()])
  |> default_timeout_ms(30_000)
  |> runner.coverage(
    coverage.new()
    |> show_missing()
    |> minimum_percent(100.0),
  )
  |> exit_on_failure()
  |> runner.run()
}

/// Runs in the new BEAM, which reads the arguments that `arguments` gives
/// it.
pub fn run_main(_input: Nil) -> Nil {
  command_line.main()
}

fn run_with(command: List(String)) -> Result(VmOutcome, String) {
  vm.new()
  |> arguments(command)
  |> vm.run(main: run_main, input: Nil)
  |> map_error(format_error)
}

pub fn tests() -> TestSuite {
  describe("command_line", [
    it("prints a greeting", fn() {
      use outcome <- try(run_with(["greet", "Ada"]))
      outcome.stdout
      |> should
      |> be_equal("Hello, Ada!\n")
      |> or_fail_with("expected the greeting on stdout")
    }),
    it("ends with exit code 1 for an unknown command", fn() {
      use outcome <- try(run_with(["wave"]))
      outcome.exit_code
      |> should
      |> be_equal(1)
      |> or_fail_with("expected exit code 1")
    }),
    it("ends an unknown command with a halt", fn() {
      use outcome <- try(run_with(["wave"]))
      outcome.ending
      |> should
      |> be_equal(Halted)
      |> or_fail_with("expected a halt")
    }),
    it("prints the usage to stderr for an unknown command", fn() {
      use outcome <- try(run_with(["wave"]))
      outcome.stderr
      |> should
      |> be_equal("usage: greet <name>\n")
      |> or_fail_with("expected the usage on stderr")
    }),
  ])
}
