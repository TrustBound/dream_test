//// Checks the coverage table that the guide "Test a program that ends the
//// BEAM" shows. `scripts/examples.sh` in the repository root runs it with
//// `gleam run -m guide_output`.
////
//// The test measures `src` while the tests of `command_line_test` run, so
//// every line counts only when it ran in a new BEAM. It renders the table
//// as the runner prints it, and compares it with
//// `test/outputs/coverage_table.txt`.

import command_line_test
import dream_test/coverage.{finish, no_lcov, show_missing, start}
import dream_test/file.{read}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/reporters/bdd
import dream_test/reporters/coverage.{render} as _
import dream_test/runner.{
  default_timeout_ms, exit_on_failure, results_reporters, run, silent,
}
import dream_test/unit.{describe, it}
import gleam/result.{map, replace_error, try}

/// The table that the guide shows.
const table_path = "test/outputs/coverage_table.txt"

// `new` is in `coverage`, `bdd` and `runner`, and `tests` is also the
// function of `command_line_test`, so those stay qualified.
pub fn tests() {
  describe("guide output", [
    it("the guide shows the coverage table of the tests", fn() {
      // Arrange
      let config = coverage.new() |> show_missing() |> no_lcov()
      let assert Ok(session) = start(config)

      // Act
      let _report =
        runner.new([command_line_test.tests()])
        |> silent()
        |> default_timeout_ms(30_000)
        |> run()
      use coverage_report <- try(
        finish(session)
        |> replace_error("expected the coverage run to finish"),
      )

      // Assert
      Ok(render(report: coverage_report, config: config))
      |> should
      |> be_equal(read(table_path) |> map(fn(text) { "\n" <> text }))
      |> or_fail_with("expected the table in " <> table_path)
    }),
  ])
}

pub fn main() {
  runner.new([tests()])
  |> results_reporters([bdd.new()])
  |> default_timeout_ms(60_000)
  |> exit_on_failure()
  |> run()
}
