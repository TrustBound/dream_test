import dream_test/coverage_reports/report.{
  LineCoverage, add_excluded_files, add_ignored_ranges, add_inexact_line_files,
  count_executable_lines, count_hit_lines, count_total_executable_lines,
  count_total_hit_lines, excluded_file, file, files, get_excluded_files,
  get_excluded_pattern, get_excluded_reason, get_excluded_source_path,
  get_ignored_first_line, get_ignored_last_line, get_ignored_ranges,
  get_ignored_reason, get_inexact_line_files, get_missed_ranges, get_source_path,
  ignored_range, lines, new,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/option.{None, Some}

pub fn tests() {
  describe("dream_test/coverage_reports/report", [
    it("files returns the files in the order given", fn() {
      // Act
      let actual_value =
        new([types_file(), cart_file()])
        |> files()

      // Assert
      actual_value
      |> should
      |> match_equal([types_file(), cart_file()])
      |> require_match("expected the files in the order given")
    }),
    it("get_source_path returns the path given to file", fn() {
      // Act
      let actual_value = get_source_path(cart_file())

      // Assert
      actual_value
      |> should
      |> match_equal("src/app/cart.gleam")
      |> require_match("expected src/app/cart.gleam")
    }),
    it("get_missed_ranges merges consecutive missed lines", fn() {
      // Act
      let actual_value =
        file("src/a.gleam", [
          LineCoverage(line: 5, calls: 0),
          LineCoverage(line: 1, calls: 0),
          LineCoverage(line: 2, calls: 0),
          LineCoverage(line: 3, calls: 1),
          LineCoverage(line: 7, calls: 0),
          LineCoverage(line: 8, calls: 0),
        ])
        |> get_missed_ranges()

      // Assert
      actual_value
      |> should
      |> match_equal([#(1, 2), #(5, 5), #(7, 8)])
      |> require_match("expected 1-2, 5 and 7-8")
    }),
    it("get_missed_ranges is empty when every line ran", fn() {
      // Act
      let actual_value = get_missed_ranges(types_file())

      // Assert
      actual_value
      |> should
      |> match_equal([])
      |> require_match("expected no ranges")
    }),
    it("lines returns the lines sorted by line number", fn() {
      // Act
      let actual_value = lines(cart_file())

      // Assert
      actual_value
      |> should
      |> match_equal([
        LineCoverage(line: 3, calls: 2),
        LineCoverage(line: 4, calls: 0),
        LineCoverage(line: 9, calls: 1),
      ])
      |> require_match("expected lines 3, 4, 9")
    }),
    it("count_hit_lines counts lines that ran at least once", fn() {
      // Act
      let actual_value = count_hit_lines(cart_file())

      // Assert
      actual_value
      |> should
      |> match_equal(2)
      |> require_match("expected 2 hit lines")
    }),
    it("count_executable_lines counts every line", fn() {
      // Act
      let actual_value = count_executable_lines(cart_file())

      // Assert
      actual_value
      |> should
      |> match_equal(3)
      |> require_match("expected 3 executable lines")
    }),
    it("count_total_hit_lines adds up every file", fn() {
      // Act
      let actual_value =
        new([cart_file(), types_file(), cart_file()])
        |> count_total_hit_lines()

      // Assert
      actual_value
      |> should
      |> match_equal(4)
      |> require_match("expected 4 hit lines in total")
    }),
    it("count_total_executable_lines adds up every file", fn() {
      // Act
      let actual_value =
        new([cart_file(), types_file(), cart_file()])
        |> count_total_executable_lines()

      // Assert
      actual_value
      |> should
      |> match_equal(6)
      |> require_match("expected 6 executable lines in total")
    }),
    it("a file built with file has no ignored ranges", fn() {
      // Act
      let actual_value = get_ignored_ranges(cart_file())

      // Assert
      actual_value
      |> should
      |> match_equal([])
      |> require_match("expected no ignored ranges")
    }),
    it("add_ignored_ranges adds ranges sorted by first line", fn() {
      // Act
      let actual_value =
        cart_file()
        |> add_ignored_ranges([single_range()])
        |> add_ignored_ranges([debug_range()])
        |> get_ignored_ranges()

      // Assert
      actual_value
      |> should
      |> match_equal([debug_range(), single_range()])
      |> require_match("expected 40-44, then 71")
    }),
    it("add_ignored_ranges does not change the counts", fn() {
      // Act
      let actual_value =
        cart_file()
        |> add_ignored_ranges([debug_range()])
        |> count_executable_lines()

      // Assert
      actual_value
      |> should
      |> match_equal(3)
      |> require_match("expected 3 executable lines")
    }),
    it("a report built with new has no excluded files", fn() {
      // Act
      let actual_value =
        new([cart_file()])
        |> get_excluded_files()

      // Assert
      actual_value
      |> should
      |> match_equal([])
      |> require_match("expected no excluded files")
    }),
    it("add_excluded_files adds files in the order given", fn() {
      // Act
      let actual_value =
        new([cart_file()])
        |> add_excluded_files([generated_file()])
        |> add_excluded_files([ffi_file()])
        |> get_excluded_files()

      // Assert
      actual_value
      |> should
      |> match_equal([generated_file(), ffi_file()])
      |> require_match("expected the generated file, then the FFI file")
    }),
    it("a report built with new has no inexact line files", fn() {
      // Act
      let actual_value =
        new([cart_file()])
        |> get_inexact_line_files()

      // Assert
      actual_value
      |> should
      |> match_equal([])
      |> require_match("expected no inexact line files")
    }),
    it("add_inexact_line_files adds files in the order given", fn() {
      // Act
      let actual_value =
        new([cart_file()])
        |> add_inexact_line_files(["src/app/cart.gleam"])
        |> add_inexact_line_files(["src/app/a.gleam", "src/app/b.gleam"])
        |> get_inexact_line_files()

      // Assert
      actual_value
      |> should
      |> match_equal([
        "src/app/cart.gleam",
        "src/app/a.gleam",
        "src/app/b.gleam",
      ])
      |> require_match("expected the cart file, then a, then b")
    }),
    it("get_ignored_first_line returns the first line given", fn() {
      // Act
      let actual_value = get_ignored_first_line(debug_range())

      // Assert
      actual_value
      |> should
      |> match_equal(40)
      |> require_match("expected first line 40")
    }),
    it("get_ignored_last_line returns the last line given", fn() {
      // Act
      let actual_value = get_ignored_last_line(debug_range())

      // Assert
      actual_value
      |> should
      |> match_equal(44)
      |> require_match("expected last line 44")
    }),
    it("get_ignored_reason returns the reason given", fn() {
      // Act
      let actual_value = get_ignored_reason(debug_range())

      // Assert
      actual_value
      |> should
      |> match_equal(Some("debug only"))
      |> require_match("expected Some(\"debug only\")")
    }),
    it("get_ignored_reason returns None for a marker with no text", fn() {
      // Act
      let actual_value = get_ignored_reason(single_range())

      // Assert
      actual_value
      |> should
      |> match_equal(None)
      |> require_match("expected None")
    }),
    it("get_excluded_source_path returns the path given", fn() {
      // Act
      let actual_value = get_excluded_source_path(generated_file())

      // Assert
      actual_value
      |> should
      |> match_equal("src/app/generated/db.gleam")
      |> require_match("expected src/app/generated/db.gleam")
    }),
    it("get_excluded_pattern returns the pattern given", fn() {
      // Act
      let actual_value = get_excluded_pattern(generated_file())

      // Assert
      actual_value
      |> should
      |> match_equal("src/app/generated/**")
      |> require_match("expected src/app/generated/**")
    }),
    it("get_excluded_reason returns the reason given", fn() {
      // Act
      let actual_value = get_excluded_reason(generated_file())

      // Assert
      actual_value
      |> should
      |> match_equal(Some("generated code"))
      |> require_match("expected Some(\"generated code\")")
    }),
    it("get_excluded_reason returns None for a pattern with no reason", fn() {
      // Act
      let actual_value = get_excluded_reason(ffi_file())

      // Assert
      actual_value
      |> should
      |> match_equal(None)
      |> require_match("expected None")
    }),
    it("an empty report has no lines", fn() {
      // Act
      let actual_value =
        new([])
        |> count_total_executable_lines()

      // Assert
      actual_value
      |> should
      |> match_equal(0)
      |> require_match("expected 0 lines")
    }),
  ])
}

fn cart_file() {
  file("src/app/cart.gleam", [
    LineCoverage(line: 9, calls: 1),
    LineCoverage(line: 3, calls: 2),
    LineCoverage(line: 4, calls: 0),
  ])
}

fn types_file() {
  file("src/app/types.gleam", [])
}

fn debug_range() {
  ignored_range(first_line: 40, last_line: 44, reason: Some("debug only"))
}

fn single_range() {
  ignored_range(first_line: 71, last_line: 71, reason: None)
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
