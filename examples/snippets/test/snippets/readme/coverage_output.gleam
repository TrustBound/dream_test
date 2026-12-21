//// The coverage tables that the docs show, rendered from a report and
//// compared with the output files under `test/outputs/`.

import dream_test/coverage.{
  omit_complete_files, omit_lcov, set_show_excluded, set_show_missing,
}
import dream_test/coverage_reports/report.{
  type LineCoverage, LineCoverage, add_excluded_files, add_ignored_ranges,
  add_inexact_line_files, excluded_file, file, ignored_range,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/coverage.{render} as _
import dream_test/unit.{describe, it}
import gleam/int.{range}
import gleam/list.{map, prepend, reverse}
import gleam/option.{None, Some}
import snippets_outputs.{read_after_blank_line}

pub fn tests() {
  describe("Coverage output in the docs", [
    it("shows the table with the missing lines", fn() {
      // Act
      let table =
        render(
          report: report.new([cart_file()]),
          config: coverage.new() |> set_show_missing(),
        )

      // Assert
      Ok(table)
      |> should
      |> match_equal(read_after_blank_line("coverage_table_missing"))
      |> require_match("expected test/outputs/coverage_table_missing.txt")
    }),
    it("shows the excluded lines and files", fn() {
      // Act
      let table =
        render(
          report: excluded_report(),
          config: coverage.new()
            |> omit_lcov()
            |> set_show_excluded(),
        )

      // Assert
      Ok(table)
      |> should
      |> match_equal(read_after_blank_line("coverage_table_excluded"))
      |> require_match("expected test/outputs/coverage_table_excluded.txt")
    }),
    it("shows a file with no executable lines", fn() {
      // Act
      let table =
        render(
          report: report.new([
            cart_file(),
            file("src/app/types.gleam", []),
          ]),
          config: coverage.new(),
        )

      // Assert
      Ok(table)
      |> should
      |> match_equal(read_after_blank_line("coverage_table_with_empty_file"))
      |> require_match(
        "expected test/outputs/coverage_table_with_empty_file.txt",
      )
    }),
    it("hides the complete files", fn() {
      // Act
      let table =
        render(
          report: report.new([
            complete_file("src/app/a.gleam"),
            complete_file("src/app/b.gleam"),
            cart_file(),
          ]),
          config: coverage.new() |> omit_complete_files(),
        )

      // Assert
      Ok(table)
      |> should
      |> match_equal(read_after_blank_line("coverage_table_hidden"))
      |> require_match("expected test/outputs/coverage_table_hidden.txt")
    }),
    it("warns about files that a Gleam version before 1.19 built", fn() {
      // Act
      let table =
        render(
          report: report.new([cart_file()])
            |> add_inexact_line_files(["src/app/cart.gleam"]),
          config: coverage.new(),
        )

      // Assert
      Ok(table)
      |> should
      |> match_equal(read_after_blank_line("coverage_table_inexact_lines"))
      |> require_match("expected test/outputs/coverage_table_inexact_lines.txt")
    }),
  ])
}

/// Lines 1 to 20 are executable. Lines 12 and 13 did not run.
fn cart_file() {
  file("src/app/cart.gleam", cart_lines())
}

fn cart_lines() -> List(LineCoverage) {
  range(from: 1, to: 21, with: [], run: prepend)
  |> reverse()
  |> map(fn(line) {
    case line {
      12 | 13 -> LineCoverage(line: line, calls: 0)
      _ -> LineCoverage(line: line, calls: 1)
    }
  })
}

/// Lines 1 to 20 are executable, and all of them ran.
fn complete_file(source_path: String) {
  file(
    source_path,
    range(from: 1, to: 21, with: [], run: prepend)
      |> reverse()
      |> map(fn(line) { LineCoverage(line: line, calls: 1) }),
  )
}

fn excluded_report() {
  report.new([
    cart_file()
    |> add_ignored_ranges([
      ignored_range(first_line: 40, last_line: 44, reason: Some("debug only")),
      ignored_range(first_line: 71, last_line: 71, reason: None),
    ]),
  ])
  |> add_excluded_files([
    excluded_file(
      source_path: "src/app/generated/db.gleam",
      pattern: "src/app/generated/**",
      reason: Some("generated code"),
    ),
  ])
}
