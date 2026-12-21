//// Black-box tests of `coverage.merge_lcov`.

import coverage_fixtures/sample.{classify}
import dream_test/coverage.{
  type CoverageError, LcovReadFailed, LcovSourceNotFound, MalformedLcov,
  NoLcovFilesMatched, add_lcov_source, omit_lcov, set_source_directory,
}
import dream_test/coverage_project_support.{measure, with_fixture_lock}
import dream_test/coverage_reports/report.{
  type CoverageReport, LineCoverage, count_total_hit_lines,
}
import dream_test/file.{IsDirectory, write}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, group, it}

pub fn tests() {
  describe("coverage.add_lcov_source", [
    group("merging", [
      it("adds counts per file and line from every matching file", fn() {
        // Arrange
        let directory = merge_directory()
        let _ =
          write(
            directory <> "/a.info",
            "SF:test/coverage_fixtures/sample.gleam\nDA:9,2\nDA:14,1\nend_of_record\n",
          )
        let _ =
          write(
            directory <> "/b.info",
            "SF:test/coverage_fixtures/sample.gleam\nDA:9,1\nend_of_record\n"
              <> "SF:test/coverage_fixtures/nested/deep.gleam\nDA:4,5\nend_of_record\n"
              <> "SF:src/dream_test/timing.gleam\nDA:1,7\nend_of_record\n",
          )

        // Act
        let actual_value = measure_with_merge(directory)

        // Assert
        actual_value
        |> should
        |> match_equal(
          Ok(
            report.new([
              report.file("src/dream_test/timing.gleam", [
                LineCoverage(line: 1, calls: 7),
              ]),
              report.file("test/coverage_fixtures/coverage_fixture_ffi.erl", [
                LineCoverage(line: 6, calls: 0),
              ]),
              report.file("test/coverage_fixtures/nested/deep.gleam", [
                LineCoverage(line: 4, calls: 5),
              ]),
              report.file("test/coverage_fixtures/sample.gleam", [
                LineCoverage(line: 7, calls: 1),
                LineCoverage(line: 8, calls: 1),
                LineCoverage(line: 9, calls: 3),
                LineCoverage(line: 14, calls: 1),
              ]),
            ]),
          ),
        )
        |> require_match("expected the summed counts")
      }),
      it("accepts every LCOV line kind it does not use", fn() {
        // Arrange
        let directory = merge_directory()
        let _ =
          write(
            directory <> "/all.info",
            "VER:2\nTN:unit\r\n\nSF:test/coverage_fixtures/nested/deep.gleam\n"
              <> "FN:3,answer\nFNDA:1,answer\nFNF:1\nFNH:1\n"
              <> "DA:4,2,abc123\nBRDA:4,0,0,1\nBRF:1\nBRH:1\nLF:1\nLH:1\n"
              <> "end_of_record\n",
          )

        // Act
        let actual_value = count_merged_hits(directory)

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(3))
        |> require_match("expected deep.gleam line 4 to count as hit")
      }),
    ]),

    group("errors", [
      it("returns NoLcovFilesMatched when nothing matches", fn() {
        // Arrange
        let directory = merge_directory()

        // Act
        let actual_value = get_merge_failure(directory)

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(NoLcovFilesMatched(directory <> "/*.info")))
        |> require_match("expected NoLcovFilesMatched")
      }),
      it("returns LcovReadFailed when a match is a directory", fn() {
        // Arrange
        let directory = merge_directory()
        let _ = write(directory <> "/folder.info/inside.txt", "")

        // Act
        let actual_value = get_merge_failure(directory)

        // Assert
        actual_value
        |> should
        |> match_equal(
          Ok(LcovReadFailed(
            directory <> "/folder.info",
            IsDirectory(directory <> "/folder.info"),
          )),
        )
        |> require_match("expected LcovReadFailed")
      }),
      it(
        "returns LcovSourceNotFound for a source file that does not exist",
        fn() {
          // Act
          let #(directory, result) =
            merge_error("SF:src/does_not_exist.gleam\nDA:1,1\nend_of_record\n")

          // Assert
          result
          |> should
          |> match_equal(
            Ok(LcovSourceNotFound(
              directory <> "/part.info",
              "src/does_not_exist.gleam",
            )),
          )
          |> require_match("expected LcovSourceNotFound")
        },
      ),
      it("returns MalformedLcov for a line that is not LCOV", fn() {
        // Act
        let #(directory, result) = merge_error("TN:\nhello\n")

        // Assert
        result
        |> should
        |> match_equal(malformed(
          directory,
          2,
          "hello",
          "this is not an LCOV line; LCOV lines start with TN:, SF:, DA:, LF:, LH:, FN:, FNDA:, FNF:, FNH:, BRDA:, BRF:, BRH: or VER:, or are end_of_record.",
        ))
        |> require_match("expected MalformedLcov for hello")
      }),
      it("returns MalformedLcov for DA outside a record", fn() {
        // Act
        let #(directory, result) = merge_error("DA:1,1\n")

        // Assert
        result
        |> should
        |> match_equal(malformed(
          directory,
          1,
          "DA:1,1",
          "DA appears outside a record (no SF line before it).",
        ))
        |> require_match("expected MalformedLcov for DA outside a record")
      }),
      it("returns MalformedLcov for end_of_record without SF", fn() {
        // Act
        let #(directory, result) = merge_error("end_of_record\n")

        // Assert
        result
        |> should
        |> match_equal(malformed(
          directory,
          1,
          "end_of_record",
          "end_of_record appears without an SF line before it.",
        ))
        |> require_match("expected MalformedLcov for a lone end_of_record")
      }),
      it("returns MalformedLcov for SF inside an open record", fn() {
        // Act
        let #(directory, result) =
          merge_error(
            "SF:test/coverage_fixtures/sample.gleam\nSF:test/coverage_fixtures/sample.gleam\n",
          )

        // Assert
        result
        |> should
        |> match_equal(malformed(
          directory,
          2,
          "SF:test/coverage_fixtures/sample.gleam",
          "a new SF record starts before the previous one ends with end_of_record.",
        ))
        |> require_match("expected MalformedLcov for a nested SF")
      }),
      it("returns MalformedLcov for an absolute SF path", fn() {
        // Arrange
        let line =
          "SF:" <> working_directory() <> "/test/coverage_fixtures/sample.gleam"

        // Act
        let #(directory, result) =
          merge_error(line <> "\nDA:9,1\nend_of_record\n")

        // Assert
        result
        |> should
        |> match_equal(malformed(
          directory,
          1,
          line,
          "the SF path is absolute. Write it relative to the project folder, as coverage writes it, so that it matches the measured and excluded files.",
        ))
        |> require_match("expected MalformedLcov for an absolute SF path")
      }),
      it("returns MalformedLcov for SF without a path", fn() {
        // Act
        let #(directory, result) = merge_error("SF:\n")

        // Assert
        result
        |> should
        |> match_equal(malformed(
          directory,
          1,
          "SF:",
          "SF must be followed by a source file path.",
        ))
        |> require_match("expected MalformedLcov for SF without a path")
      }),
      it("returns MalformedLcov for a DA line that is not two numbers", fn() {
        // Act
        let #(directory, result) =
          merge_error("SF:test/coverage_fixtures/sample.gleam\nDA:x,1\n")

        // Assert
        result
        |> should
        |> match_equal(malformed(
          directory,
          2,
          "DA:x,1",
          "DA must be DA:line,count (with an optional checksum), where line is 1 or more and count is 0 or more.",
        ))
        |> require_match("expected MalformedLcov for DA:x,1")
      }),
      it(
        "returns MalformedLcov for a DA line with the wrong number of fields",
        fn() {
          // Act
          let #(directory, result) =
            merge_error("SF:test/coverage_fixtures/sample.gleam\nDA:1\n")

          // Assert
          result
          |> should
          |> match_equal(malformed(
            directory,
            2,
            "DA:1",
            "DA must be DA:line,count (with an optional checksum), where line is 1 or more and count is 0 or more.",
          ))
          |> require_match("expected MalformedLcov for DA:1")
        },
      ),
      it("returns MalformedLcov when the file ends inside a record", fn() {
        // Act
        let #(directory, result) =
          merge_error("SF:test/coverage_fixtures/sample.gleam\nDA:7,1\n")

        // Assert
        result
        |> should
        |> match_equal(malformed(
          directory,
          1,
          "SF:test/coverage_fixtures/sample.gleam",
          "this record never ends; every SF record must end with end_of_record.",
        ))
        |> require_match("expected MalformedLcov for a missing end_of_record")
      }),
    ]),
  ])
}

/// A new, empty directory for one test's LCOV files.
fn merge_directory() -> String {
  "build/coverage/merge_tests/" <> unique_name()
}

@external(erlang, "dream_test_coverage_test_ffi", "unique_name")
fn unique_name() -> String

@external(erlang, "dream_test_coverage_test_ffi", "working_directory")
fn working_directory() -> String

/// Measure `classify(1)` on the fixtures, merging `<directory>/*.info`.
fn measure_with_merge(
  directory: String,
) -> Result(CoverageReport, CoverageError) {
  with_fixture_lock(fn() {
    measure(
      coverage.new()
        |> set_source_directory("test/coverage_fixtures")
        |> omit_lcov()
        |> add_lcov_source(directory <> "/*.info"),
      fn() { classify(1) },
    )
  })
}

/// Merge one LCOV file holding `text`, and return the finish error.
fn merge_error(text: String) -> #(String, Result(CoverageError, String)) {
  let directory = merge_directory()
  let _ = write(directory <> "/part.info", text)
  #(directory, case measure_with_merge(directory) {
    Error(error) -> Ok(error)
    other -> Error(string_of(other))
  })
}

@external(erlang, "dream_test_coverage_test_ffi", "format")
fn string_of(value: a) -> String

fn malformed(
  directory: String,
  line_number: Int,
  line: String,
  problem: String,
) -> Result(CoverageError, String) {
  Ok(MalformedLcov(directory <> "/part.info", line_number, line, problem))
}

fn count_merged_hits(directory: String) {
  case measure_with_merge(directory) {
    Ok(coverage_report) -> Ok(count_total_hit_lines(coverage_report))
    other -> Error(string_of(other))
  }
}

fn get_merge_failure(directory: String) {
  case measure_with_merge(directory) {
    Error(error) -> Ok(error)
    other -> Error(string_of(other))
  }
}
