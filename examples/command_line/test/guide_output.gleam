//// Checks the coverage table that the guide "Test a program that ends the
//// BEAM" shows. `scripts/examples.sh` in the repository root runs it with
//// `gleam run -m guide_output`.
////
//// The test measures `src` while the tests of `command_line_test` run, so
//// every line counts only when it ran in a new BEAM. It renders the table
//// as the runner prints it, and compares it with
//// `test/outputs/coverage_table.txt`.

import command_line_test
import dream_test/coverage.{finish, omit_lcov, set_show_missing, start}
import dream_test/file.{read}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd
import dream_test/reporters/coverage.{format_coverage_error, render} as _
import dream_test/runner.{
  run, set_default_timeout_ms, set_exit_on_failure, set_results_reporters,
  silent,
}
import dream_test/unit.{describe, it}
import gleam/result.{map, map_error, try}

/// The table that the guide shows.
const table_path = "test/outputs/coverage_table.txt"

// `new` is in `coverage`, `bdd` and `runner`, and `tests` is also the
// function of `command_line_test`, so those stay qualified.
pub fn tests() {
  describe("guide output", [
    it("the guide shows the coverage table of the tests", fn() {
      // Arrange
      let config = coverage.new() |> set_show_missing() |> omit_lcov()
      let assert Ok(session) = start(config)

      // Act
      let _report =
        runner.new([command_line_test.tests()])
        |> silent()
        |> set_default_timeout_ms(30_000)
        |> run()
      use coverage_report <- try(
        finish(session)
        |> map_error(format_coverage_error),
      )

      // Assert
      Ok(render(report: coverage_report, config: config))
      |> should
      |> match_equal(read(table_path) |> map(fn(text) { "\n" <> text }))
      |> require_match("expected the table in " <> table_path)
    }),
  ])
}

pub fn main() {
  runner.new([tests()])
  |> set_results_reporters([bdd.new()])
  |> set_default_timeout_ms(60_000)
  |> set_exit_on_failure()
  |> run()
}
