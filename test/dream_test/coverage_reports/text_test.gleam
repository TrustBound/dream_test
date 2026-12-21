import dream_test/coverage_reports/report.{
  LineCoverage, add_excluded_files, add_ignored_ranges, excluded_file, file,
  ignored_range, new,
}
import dream_test/coverage_reports/text.{
  format_excluded_file, format_excluded_summary, format_file_count,
  format_ignored_range, format_line_counts, format_line_range,
  format_missed_lines, format_safe_markup, percent,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/option.{None, Some}

pub fn tests() {
  describe("dream_test/coverage_reports/text", [
    it("percent rounds down to one decimal place", fn() {
      // Act
      let actual_value = percent(hit: 58, total: 60)

      // Assert
      actual_value
      |> should
      |> match_equal("96.6%")
      |> require_match("expected 96.6%")
    }),
    it("percent is - with no executable lines", fn() {
      // Act
      let actual_value = percent(hit: 0, total: 0)

      // Assert
      actual_value
      |> should
      |> match_equal("-")
      |> require_match("expected -")
    }),
    it("format_line_counts writes hit/total", fn() {
      // Act
      let actual_value = format_line_counts(hit: 18, total: 20)

      // Assert
      actual_value
      |> should
      |> match_equal("18/20")
      |> require_match("expected 18/20")
    }),
    it("format_file_count writes one file without an s", fn() {
      // Act
      let actual_value = format_file_count(1)

      // Assert
      actual_value
      |> should
      |> match_equal("1 file")
      |> require_match("expected 1 file")
    }),
    it("format_file_count writes more files with an s", fn() {
      // Act
      let actual_value = format_file_count(2)

      // Assert
      actual_value
      |> should
      |> match_equal("2 files")
      |> require_match("expected 2 files")
    }),
    it("format_line_range writes first-last", fn() {
      // Act
      let actual_value = format_line_range(first: 12, last: 13)

      // Assert
      actual_value
      |> should
      |> match_equal("12-13")
      |> require_match("expected 12-13")
    }),
    it("format_line_range writes one number for one line", fn() {
      // Act
      let actual_value = format_line_range(first: 7, last: 7)

      // Assert
      actual_value
      |> should
      |> match_equal("7")
      |> require_match("expected 7")
    }),
    it("format_missed_lines writes the missed ranges in line order", fn() {
      // Act
      let actual_value = format_missed_lines(missed_file())

      // Assert
      actual_value
      |> should
      |> match_equal(["12-13", "20"])
      |> require_match("expected 12-13 and 20")
    }),
    it("format_ignored_range adds the reason in parentheses", fn() {
      // Act
      let actual_value = format_ignored_range(debug_range())

      // Assert
      actual_value
      |> should
      |> match_equal("40-44 (debug only)")
      |> require_match("expected the range and the reason")
    }),
    it("format_ignored_range writes only the range without a reason", fn() {
      // Act
      let actual_value = format_ignored_range(single_range())

      // Assert
      actual_value
      |> should
      |> match_equal("71")
      |> require_match("expected 71")
    }),
    it("format_excluded_file names the pattern and the reason", fn() {
      // Act
      let actual_value = format_excluded_file(generated_file())

      // Assert
      actual_value
      |> should
      |> match_equal("excluded: matches src/app/generated/** (generated code)")
      |> require_match("expected the pattern and the reason")
    }),
    it("format_excluded_file names only the pattern without a reason", fn() {
      // Act
      let actual_value = format_excluded_file(ffi_file())

      // Assert
      actual_value
      |> should
      |> match_equal("excluded: matches src/**/*_ffi.erl")
      |> require_match("expected the pattern")
    }),
    it("format_excluded_summary is None when nothing is left out", fn() {
      // Act
      let actual_value = format_excluded_summary(new([missed_file()]))

      // Assert
      actual_value
      |> should
      |> match_equal(None)
      |> require_match("expected None")
    }),
    it("format_excluded_summary counts excluded files only", fn() {
      // Act
      let actual_value =
        new([missed_file()])
        |> add_excluded_files([generated_file(), ffi_file()])
        |> format_excluded_summary()

      // Assert
      actual_value
      |> should
      |> match_equal(Some("Excluded: 2 files"))
      |> require_match("expected 2 files")
    }),
    it("format_excluded_summary counts ignored lines only", fn() {
      // Act
      let actual_value =
        new([ignored_file([single_range()])])
        |> format_excluded_summary()

      // Assert
      actual_value
      |> should
      |> match_equal(Some("Excluded: 1 line in 1 file"))
      |> require_match("expected 1 line in 1 file")
    }),
    it("format_excluded_summary counts files and lines", fn() {
      // Act
      let actual_value =
        new([ignored_file([debug_range(), single_range()])])
        |> add_excluded_files([generated_file()])
        |> format_excluded_summary()

      // Assert
      actual_value
      |> should
      |> match_equal(Some("Excluded: 1 file, 6 lines in 1 file"))
      |> require_match("expected 1 file and 6 lines")
    }),
    it("format_safe_markup escapes the five markup characters", fn() {
      // Act
      let actual_value = format_safe_markup("<a href=\"x\">Tom & Jerry's</a>")

      // Assert
      actual_value
      |> should
      |> match_equal(
        "&lt;a href=&quot;x&quot;&gt;Tom &amp; Jerry&apos;s&lt;/a&gt;",
      )
      |> require_match("expected the escaped text")
    }),
  ])
}

fn missed_file() {
  file("src/app/cart.gleam", [
    LineCoverage(line: 12, calls: 0),
    LineCoverage(line: 13, calls: 0),
    LineCoverage(line: 15, calls: 1),
    LineCoverage(line: 20, calls: 0),
  ])
}

fn ignored_file(ranges) {
  file("src/app/cart.gleam", [])
  |> add_ignored_ranges(ranges)
}

fn generated_file() {
  excluded_file(
    source_path: "src/app/generated/db.gleam",
    pattern: "src/app/generated/**",
    reason: Some("generated code"),
  )
}

fn ffi_file() {
  excluded_file(
    source_path: "src/app_ffi.erl",
    pattern: "src/**/*_ffi.erl",
    reason: None,
  )
}

fn debug_range() {
  ignored_range(first_line: 40, last_line: 44, reason: Some("debug only"))
}

fn single_range() {
  ignored_range(first_line: 71, last_line: 71, reason: None)
}
