import dream_test/coverage_reports/report.{
  LineCoverage, get_excluded_files, get_excluded_reason, get_ignored_first_line,
  get_ignored_ranges, get_ignored_reason, get_inexact_line_files,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/option.{None, Some}
import snippets/doc/coverage/report/add_excluded_files.{
  report_with_generated_file_excluded,
}
import snippets/doc/coverage/report/add_ignored_ranges.{
  cart_file_with_debug_lines_ignored,
}
import snippets/doc/coverage/report/add_inexact_line_files.{
  report_with_inexact_cart_lines,
}
import snippets/doc/coverage/report/excluded_file.{generated_database_file}
import snippets/doc/coverage/report/excluded_files.{excluded_files_of_report}
import snippets/doc/coverage/report/excluded_pattern.{
  excluded_pattern_is_generated_folder,
}
import snippets/doc/coverage/report/excluded_reason.{
  excluded_reason_is_generated_code,
}
import snippets/doc/coverage/report/excluded_source_path.{
  excluded_path_is_generated_database,
}
import snippets/doc/coverage/report/executable_line_count.{
  two_lines_are_executable,
}
import snippets/doc/coverage/report/file.{cart_file_with_sorted_lines}
import snippets/doc/coverage/report/files.{files_of_report}
import snippets/doc/coverage/report/hit_line_count.{one_line_was_hit}
import snippets/doc/coverage/report/ignored_first_line.{
  range_starts_at_line_forty,
}
import snippets/doc/coverage/report/ignored_last_line.{
  range_ends_at_line_forty_four,
}
import snippets/doc/coverage/report/ignored_range.{debug_only_range}
import snippets/doc/coverage/report/ignored_ranges.{ignored_ranges_of_cart_file}
import snippets/doc/coverage/report/ignored_reason.{range_reason_is_debug_only}
import snippets/doc/coverage/report/inexact_line_files.{
  inexact_line_files_of_report,
}
import snippets/doc/coverage/report/lines.{lines_of_file}
import snippets/doc/coverage/report/missed_ranges.{missed_ranges_of_file}
import snippets/doc/coverage/report/module.{print_summary}
import snippets/doc/coverage/report/module_import_style.{cart_report}
import snippets/doc/coverage/report/new.{report_with_one_file}
import snippets/doc/coverage/report/source_path.{source_path_of_cart_file}
import snippets/doc/coverage/report/total_executable_line_count.{
  executable_lines_in_all_files,
}
import snippets/doc/coverage/report/total_hit_line_count.{hit_lines_in_all_files}
import snippets_child_vm.{ChildRun, it_runs_in_child_vm, run}

pub fn tests() {
  describe("Doc examples: coverage/report", [
    it_runs_in_child_vm("print_summary prints one line for each file", fn() {
      // Act
      let result =
        run("snippets/doc/coverage/report/tests", "print_summary_of_two_files")

      // Assert
      result
      |> should
      |> match_equal(
        Ok(ChildRun(
          status: 0,
          output: "src/app/cart.gleam: 2/3\nsrc/app/order.gleam: 0/1\n",
          error_output: "",
        )),
      )
      |> require_match("expected the lines that ran in each file")
    }),
    it("cart_report gives the documented result", fn() {
      // Act
      let result = cart_report()

      // Assert
      result
      |> should
      |> match_equal(
        report.new([
          report.file("src/app/cart.gleam", [LineCoverage(line: 3, calls: 1)]),
        ]),
      )
      |> require_match("expected cart_report to give the documented result")
    }),
    it("debug_only_range keeps the first line", fn() {
      // Arrange
      let range = debug_only_range()

      // Act
      let result = get_ignored_first_line(range)

      // Assert
      result
      |> should
      |> match_equal(40)
      |> require_match("expected debug_only_range to start at line 40")
    }),
    it("debug_only_range keeps the reason", fn() {
      // Arrange
      let range = debug_only_range()

      // Act
      let result = get_ignored_reason(range)

      // Assert
      result
      |> should
      |> match_equal(Some("debug only"))
      |> require_match("expected debug_only_range to keep its reason")
    }),
    it("range_starts_at_line_forty gives the documented result", fn() {
      // Act
      let result = range_starts_at_line_forty()

      // Assert
      result
      |> should
      |> match_equal(40)
      |> require_match(
        "expected range_starts_at_line_forty to give the documented result",
      )
    }),
    it("range_ends_at_line_forty_four gives the documented result", fn() {
      // Act
      let result = range_ends_at_line_forty_four()

      // Assert
      result
      |> should
      |> match_equal(44)
      |> require_match(
        "expected range_ends_at_line_forty_four to give the documented result",
      )
    }),
    it("range_reason_is_debug_only gives the documented result", fn() {
      // Act
      let result = range_reason_is_debug_only()

      // Assert
      result
      |> should
      |> match_equal(Some("debug only"))
      |> require_match(
        "expected range_reason_is_debug_only to give the documented result",
      )
    }),
    it("generated_database_file holds the expected value", fn() {
      // Arrange
      let value = generated_database_file()

      // Act
      let result = get_excluded_reason(value)

      // Assert
      result
      |> should
      |> match_equal(Some("generated code"))
      |> require_match(
        "expected generated_database_file to hold the expected value",
      )
    }),
    it("excluded_path_is_generated_database gives the documented result", fn() {
      // Act
      let result = excluded_path_is_generated_database()

      // Assert
      result
      |> should
      |> match_equal("src/app/generated/db.gleam")
      |> require_match(
        "expected excluded_path_is_generated_database to give the documented result",
      )
    }),
    it("excluded_pattern_is_generated_folder gives the documented result", fn() {
      // Act
      let result = excluded_pattern_is_generated_folder()

      // Assert
      result
      |> should
      |> match_equal("src/app/generated/**")
      |> require_match(
        "expected excluded_pattern_is_generated_folder to give the documented result",
      )
    }),
    it("excluded_reason_is_generated_code gives the documented result", fn() {
      // Act
      let result = excluded_reason_is_generated_code()

      // Assert
      result
      |> should
      |> match_equal(Some("generated code"))
      |> require_match(
        "expected excluded_reason_is_generated_code to give the documented result",
      )
    }),
    it("report_with_one_file holds the expected value", fn() {
      // Arrange
      let value = report_with_one_file()

      // Act
      let result = report.files(value)

      // Assert
      result
      |> should
      |> match_equal([
        report.file("src/app/cart.gleam", [LineCoverage(line: 3, calls: 1)]),
      ])
      |> require_match(
        "expected report_with_one_file to hold the expected value",
      )
    }),
    it("cart_file_with_sorted_lines holds the expected value", fn() {
      // Arrange
      let value = cart_file_with_sorted_lines()

      // Act
      let result = report.lines(value)

      // Assert
      result
      |> should
      |> match_equal([
        LineCoverage(line: 3, calls: 2),
        LineCoverage(line: 4, calls: 0),
      ])
      |> require_match(
        "expected cart_file_with_sorted_lines to hold the expected value",
      )
    }),
    it("cart_file_with_debug_lines_ignored holds the expected value", fn() {
      // Arrange
      let value = cart_file_with_debug_lines_ignored()

      // Act
      let result = get_ignored_ranges(value)

      // Assert
      result
      |> should
      |> match_equal([
        report.ignored_range(
          first_line: 40,
          last_line: 44,
          reason: Some("debug only"),
        ),
      ])
      |> require_match(
        "expected cart_file_with_debug_lines_ignored to hold the expected value",
      )
    }),
    it("ignored_ranges_of_cart_file gives the documented result", fn() {
      // Act
      let result = ignored_ranges_of_cart_file()

      // Assert
      result
      |> should
      |> match_equal([
        report.ignored_range(first_line: 71, last_line: 71, reason: None),
      ])
      |> require_match(
        "expected ignored_ranges_of_cart_file to give the documented result",
      )
    }),
    it("report_with_generated_file_excluded holds the expected value", fn() {
      // Arrange
      let value = report_with_generated_file_excluded()

      // Act
      let result = get_excluded_files(value)

      // Assert
      result
      |> should
      |> match_equal([
        report.excluded_file(
          source_path: "src/app/generated/db.gleam",
          pattern: "src/app/generated/**",
          reason: Some("generated code"),
        ),
      ])
      |> require_match(
        "expected report_with_generated_file_excluded to hold the expected value",
      )
    }),
    it("excluded_files_of_report gives the documented result", fn() {
      // Act
      let result = excluded_files_of_report()

      // Assert
      result
      |> should
      |> match_equal([
        report.excluded_file(
          source_path: "src/app/generated/db.gleam",
          pattern: "src/app/generated/**",
          reason: None,
        ),
      ])
      |> require_match(
        "expected excluded_files_of_report to give the documented result",
      )
    }),
    it("report_with_inexact_cart_lines holds the expected value", fn() {
      // Arrange
      let value = report_with_inexact_cart_lines()

      // Act
      let result = get_inexact_line_files(value)

      // Assert
      result
      |> should
      |> match_equal(["src/app/cart.gleam"])
      |> require_match(
        "expected report_with_inexact_cart_lines to hold the expected value",
      )
    }),
    it("inexact_line_files_of_report gives the documented result", fn() {
      // Act
      let result = inexact_line_files_of_report()

      // Assert
      result
      |> should
      |> match_equal(["src/app/cart.gleam"])
      |> require_match(
        "expected inexact_line_files_of_report to give the documented result",
      )
    }),
    it("files_of_report gives the documented result", fn() {
      // Act
      let result = files_of_report()

      // Assert
      result
      |> should
      |> match_equal([
        report.file("src/app/cart.gleam", [LineCoverage(line: 3, calls: 1)]),
      ])
      |> require_match("expected files_of_report to give the documented result")
    }),
    it("source_path_of_cart_file gives the documented result", fn() {
      // Act
      let result = source_path_of_cart_file()

      // Assert
      result
      |> should
      |> match_equal("src/app/cart.gleam")
      |> require_match(
        "expected source_path_of_cart_file to give the documented result",
      )
    }),
    it("lines_of_file gives the documented result", fn() {
      // Act
      let result = lines_of_file()

      // Assert
      result
      |> should
      |> match_equal([LineCoverage(line: 3, calls: 1)])
      |> require_match("expected lines_of_file to give the documented result")
    }),
    it("missed_ranges_of_file gives the documented result", fn() {
      // Act
      let result = missed_ranges_of_file()

      // Assert
      result
      |> should
      |> match_equal([#(1, 2), #(5, 5)])
      |> require_match(
        "expected missed_ranges_of_file to give the documented result",
      )
    }),
    it("one_line_was_hit gives the documented result", fn() {
      // Act
      let result = one_line_was_hit()

      // Assert
      result
      |> should
      |> match_equal(1)
      |> require_match(
        "expected one_line_was_hit to give the documented result",
      )
    }),
    it("two_lines_are_executable gives the documented result", fn() {
      // Act
      let result = two_lines_are_executable()

      // Assert
      result
      |> should
      |> match_equal(2)
      |> require_match(
        "expected two_lines_are_executable to give the documented result",
      )
    }),
    it("hit_lines_in_all_files gives the documented result", fn() {
      // Act
      let result = hit_lines_in_all_files()

      // Assert
      result
      |> should
      |> match_equal(2)
      |> require_match(
        "expected hit_lines_in_all_files to give the documented result",
      )
    }),
    it("executable_lines_in_all_files gives the documented result", fn() {
      // Act
      let result = executable_lines_in_all_files()

      // Assert
      result
      |> should
      |> match_equal(3)
      |> require_match(
        "expected executable_lines_in_all_files to give the documented result",
      )
    }),
  ])
}

/// For the child VM: print the summary of a report of two files, where two
/// of the three lines of the first file ran.
pub fn print_summary_of_two_files() -> Nil {
  print_summary(
    report.new([
      report.file("src/app/cart.gleam", [
        LineCoverage(line: 1, calls: 1),
        LineCoverage(line: 2, calls: 4),
        LineCoverage(line: 3, calls: 0),
      ]),
      report.file("src/app/order.gleam", [LineCoverage(line: 1, calls: 0)]),
    ]),
  )
}
