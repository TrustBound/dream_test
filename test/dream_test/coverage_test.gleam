//// Black-box tests of `dream_test/coverage`.
////
//// Tests that measure the shared fixtures hold the fixture lock, so no two
//// of them measure the same modules at the same time.

import coverage_fixtures/nested/deep.{answer}
import coverage_fixtures/sample.{classify}
import dream_test/coverage.{
  type CoverageConfig, type CoverageError, type CoverageSession,
  BelowMinimumPercent, CoberturaWriteFailed, HtmlDeleteFailed,
  HtmlFileSourceReadFailed, HtmlFileWriteFailed, HtmlSourceReadFailed,
  HtmlWriteFailed, InvalidMinimumPercent, JsonWriteFailed, LcovWriteFailed,
  MarkdownWriteFailed, ModuleAlreadyMeasured, NoSourceFiles,
  SourceDirectoryNotFound, SourceDirectoryOutsideSourceRoot, color, finish,
  get_lcov_file, is_color_enabled, is_hiding_complete, is_showing_excluded,
  is_showing_missing, is_sorted_by_coverage, minimum, omit_complete_files,
  omit_lcov, set_cobertura_path, set_html_file, set_html_path, set_json_path,
  set_lcov_path, set_markdown_path, set_minimum_percent,
  set_minimum_percent_per_file, set_show_excluded, set_show_missing,
  set_source_directory, sort_by_coverage, start, validate_minimum,
}
import dream_test/coverage_project_support.{
  add_source, compile_source, make_unreadable, project, project_config,
  unique_name, with_fixture_lock,
}
import dream_test/coverage_reports/report.{
  type CoverageReport, type LineCoverage, LineCoverage, files, get_source_path,
  lines,
}
import dream_test/file.{
  FileSystemError, IsDirectory, NotFound, PermissionDenied, read, write,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, group, it}
import gleam/dynamic.{type Dynamic}
import gleam/list.{map, reverse}
import gleam/option.{None, Some}
import gleam/result
import gleam/string.{concat, contains, split_once}

pub fn tests() {
  describe("dream_test/coverage", [
    group("settings", [
      it("new does not show missing lines", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> is_showing_missing()

        // Assert
        actual_value
        |> should
        |> match_equal(False)
        |> require_match("expected missing lines to be hidden by default")
      }),
      it("new does not show excluded lines and files", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> is_showing_excluded()

        // Assert
        actual_value
        |> should
        |> match_equal(False)
        |> require_match("expected exclusions to be listed only on request")
      }),
      it("set_show_excluded turns the Excluded column on", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> set_show_excluded()
          |> is_showing_excluded()

        // Assert
        actual_value
        |> should
        |> match_equal(True)
        |> require_match("expected exclusions to be listed")
      }),
      it("set_show_missing turns the Missing column on", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> set_show_missing()
          |> is_showing_missing()

        // Assert
        actual_value
        |> should
        |> match_equal(True)
        |> require_match("expected missing lines to be shown")
      }),
      it("new prints the table without colour", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> is_color_enabled()

        // Assert
        actual_value
        |> should
        |> match_equal(False)
        |> require_match("expected no colour by default")
      }),
      it("color turns colour on", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> color()
          |> is_color_enabled()

        // Assert
        actual_value
        |> should
        |> match_equal(True)
        |> require_match("expected colour")
      }),
      it("new does not sort by coverage", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> is_sorted_by_coverage()

        // Assert
        actual_value
        |> should
        |> match_equal(False)
        |> require_match("expected the report order by default")
      }),
      it("sort_by_coverage turns the coverage order on", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> sort_by_coverage()
          |> is_sorted_by_coverage()

        // Assert
        actual_value
        |> should
        |> match_equal(True)
        |> require_match("expected the coverage order")
      }),
      it("new does not hide complete files", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> is_hiding_complete()

        // Assert
        actual_value
        |> should
        |> match_equal(False)
        |> require_match("expected every file to be shown by default")
      }),
      it("omit_complete_files turns hiding complete files on", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> omit_complete_files()
          |> is_hiding_complete()

        // Assert
        actual_value
        |> should
        |> match_equal(True)
        |> require_match("expected complete files to be hidden")
      }),
      it("new sets no minimum", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> minimum()

        // Assert
        actual_value
        |> should
        |> match_equal(None)
        |> require_match("expected no minimum")
      }),
      it("minimum returns the value given to set_minimum_percent", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> set_minimum_percent(80.0)
          |> minimum()

        // Assert
        actual_value
        |> should
        |> match_equal(Some(80.0))
        |> require_match("expected 80.0")
      }),
      it("new writes LCOV to build/coverage/lcov.info", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> get_lcov_file()

        // Assert
        actual_value
        |> should
        |> match_equal(Some("build/coverage/lcov.info"))
        |> require_match("expected the default LCOV path")
      }),
      it("set_lcov_path changes the LCOV file", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> set_lcov_path("build/coverage/unit.lcov")
          |> get_lcov_file()

        // Assert
        actual_value
        |> should
        |> match_equal(Some("build/coverage/unit.lcov"))
        |> require_match("expected the new LCOV path")
      }),
      it("omit_lcov turns the LCOV file off", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> omit_lcov()
          |> get_lcov_file()

        // Assert
        actual_value
        |> should
        |> match_equal(None)
        |> require_match("expected no LCOV file")
      }),
    ]),

    group("start errors", [
      it("returns SourceDirectoryNotFound for a missing directory", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> set_source_directory("src/no_such_directory")
          |> start()
          |> start_error()

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(SourceDirectoryNotFound("src/no_such_directory")))
        |> require_match("expected SourceDirectoryNotFound")
      }),
      it(
        "returns SourceDirectoryOutsideSourceRoot outside src, test and dev",
        fn() {
          // Act
          let actual_value =
            coverage.new()
            |> set_source_directory("examples/snippets/src")
            |> start()
            |> start_error()

          // Assert
          actual_value
          |> should
          |> match_equal(
            Ok(SourceDirectoryOutsideSourceRoot("examples/snippets/src")),
          )
          |> require_match("expected SourceDirectoryOutsideSourceRoot")
        },
      ),
      it("returns NoSourceFiles for a directory without source files", fn() {
        // Arrange
        let directory = "test/tmp/coverage_api_test/empty_" <> unique_name()
        let _ = write(directory <> "/notes.txt", "not source")

        // Act
        let actual_value =
          coverage.new()
          |> set_source_directory(directory)
          |> start()
          |> start_error()

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(NoSourceFiles(directory)))
        |> require_match("expected NoSourceFiles")
      }),
      it("returns InvalidMinimumPercent for a negative minimum", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> set_minimum_percent(-1.0)
          |> start()
          |> start_error()

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(InvalidMinimumPercent(-1.0)))
        |> require_match("expected InvalidMinimumPercent for -1.0")
      }),
      it("returns InvalidMinimumPercent for a minimum above 100", fn() {
        // Act
        let actual_value =
          coverage.new()
          |> set_minimum_percent(100.5)
          |> start()
          |> start_error()

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(InvalidMinimumPercent(100.5)))
        |> require_match("expected InvalidMinimumPercent for 100.5")
      }),
      it("returns ModuleAlreadyMeasured for a second start", fn() {
        // Act
        let actual_value =
          with_fixture_lock(fn() {
            let assert Ok(first) = start(fixture_config())
            let second = start(fixture_config()) |> start_error()
            let _ = finish(first)
            second
          })

        // Assert
        actual_value
        |> should
        |> match_equal(
          Ok(ModuleAlreadyMeasured(
            "coverage_fixture_ffi",
            "test/coverage_fixtures/coverage_fixture_ffi.erl",
          )),
        )
        |> require_match("expected ModuleAlreadyMeasured")
      }),
    ]),

    group("start and finish", [
      it("report every source file with each executable line", fn() {
        // Act
        let actual_value = get_classification_lines()

        // Assert
        actual_value
        |> should
        |> match_equal(
          Ok([
            #("test/coverage_fixtures/coverage_fixture_ffi.erl", [
              LineCoverage(line: 6, calls: 0),
            ]),
            #("test/coverage_fixtures/nested/deep.gleam", [
              LineCoverage(line: 4, calls: 0),
            ]),
            #("test/coverage_fixtures/sample.gleam", [
              LineCoverage(line: 7, calls: 1),
              LineCoverage(line: 8, calls: 1),
              LineCoverage(line: 9, calls: 0),
              LineCoverage(line: 14, calls: 0),
            ]),
          ]),
        )
        |> require_match("expected the fixture lines")
      }),
      it("measure a folder inside a source root with its module names", fn() {
        // Act
        let actual_value =
          with_fixture_lock(fn() {
            let config =
              fixture_config()
              |> set_source_directory("./test/coverage_fixtures/nested/")
            measure_answer(config)
          })

        // Assert
        actual_value
        |> should
        |> match_equal(
          Ok(
            report.new([
              report.file("test/coverage_fixtures/nested/deep.gleam", [
                LineCoverage(line: 4, calls: 1),
              ]),
            ]),
          ),
        )
        |> require_match("expected nested@deep to be measured")
      }),
      it("write the LCOV file", fn() {
        // Arrange
        let path =
          "test/tmp/coverage_api_test/lcov_" <> unique_name() <> ".info"
        let _ = measure_classify(fixture_config() |> set_lcov_path(path))

        // Act
        let actual_value = read(path)

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(
          "TN:\nSF:test/coverage_fixtures/coverage_fixture_ffi.erl\nDA:6,0\nLF:1\nLH:0\nend_of_record\n"
          <> "TN:\nSF:test/coverage_fixtures/nested/deep.gleam\nDA:4,0\nLF:1\nLH:0\nend_of_record\n"
          <> "TN:\nSF:test/coverage_fixtures/sample.gleam\nDA:7,1\nDA:8,1\nDA:9,0\nDA:14,0\nLF:4\nLH:2\nend_of_record\n",
        ))
        |> require_match("expected the LCOV records")
      }),
      it("return LcovWriteFailed when the LCOV path is a directory", fn() {
        // Act
        let actual_value =
          measure_classify(fixture_config() |> set_lcov_path("test"))

        // Assert
        actual_value
        |> should
        |> match_equal(Error(LcovWriteFailed("test", IsDirectory("test"))))
        |> require_match("expected LcovWriteFailed")
      }),
      it("write the JSON, Cobertura and Markdown files", fn() {
        // Arrange
        let json_path = output_path("coverage.json")
        let cobertura_path = output_path("cobertura.xml")
        let markdown_path = output_path("coverage.md")
        let _ =
          measure_classify(
            fixture_config()
            |> set_minimum_percent(10.0)
            |> set_minimum_percent_per_file(5.0)
            |> set_json_path(json_path)
            |> set_cobertura_path(cobertura_path)
            |> set_markdown_path(markdown_path),
          )

        // Act
        let actual_value = #(
          read(json_path),
          result.map(read(cobertura_path), without_timestamp),
          read(markdown_path),
        )

        // Assert
        actual_value
        |> should
        |> match_equal(#(
          Ok(fixture_json()),
          Ok(fixture_cobertura()),
          Ok(fixture_markdown()),
        ))
        |> require_match("expected the three files")
      }),
      it("return JsonWriteFailed when the JSON path is a directory", fn() {
        // Act
        let actual_value =
          measure_classify(fixture_config() |> set_json_path("test"))

        // Assert
        actual_value
        |> should
        |> match_equal(Error(JsonWriteFailed("test", IsDirectory("test"))))
        |> require_match("expected JsonWriteFailed")
      }),
      it(
        "return CoberturaWriteFailed when the Cobertura path is a directory",
        fn() {
          // Act
          let actual_value =
            measure_classify(fixture_config() |> set_cobertura_path("test"))

          // Assert
          actual_value
          |> should
          |> match_equal(
            Error(CoberturaWriteFailed("test", IsDirectory("test"))),
          )
          |> require_match("expected CoberturaWriteFailed")
        },
      ),
      it(
        "return MarkdownWriteFailed when the Markdown path is a directory",
        fn() {
          // Act
          let actual_value =
            measure_classify(fixture_config() |> set_markdown_path("test"))

          // Assert
          actual_value
          |> should
          |> match_equal(
            Error(MarkdownWriteFailed("test", IsDirectory("test"))),
          )
          |> require_match("expected MarkdownWriteFailed")
        },
      ),
      it("write the HTML index and a page per file", fn() {
        // Arrange
        let directory = output_path("html")
        let _ = measure_classify(fixture_config() |> set_html_path(directory))

        // Act
        let actual_value = #(
          is_ok(read(directory <> "/index.html")),
          is_ok(read(
            directory <> "/files/test/coverage_fixtures/sample.gleam.html",
          )),
          is_ok(read(
            directory
            <> "/files/test/coverage_fixtures/coverage_fixture_ffi.erl.html",
          )),
          result.map(
            read(
              directory
              <> "/files/test/coverage_fixtures/nested/deep.gleam.html",
            ),
            html_body,
          ),
        )

        // Assert
        actual_value
        |> should
        |> match_equal(#(True, True, True, Ok(fixture_deep_page_body())))
        |> require_match("expected the index and three pages")
      }),
      it("return HtmlWriteFailed when a page path is a directory", fn() {
        // Arrange
        let directory = output_path("html_blocked")
        let index_path = directory <> "/index.html"
        let _ = write(index_path <> "/blocker", "")

        // Act
        let actual_value =
          measure_classify(fixture_config() |> set_html_path(directory))

        // Assert
        actual_value
        |> should
        |> match_equal(
          Error(HtmlWriteFailed(index_path, IsDirectory(index_path))),
        )
        |> require_match("expected HtmlWriteFailed")
      }),
      it("return HtmlWriteFailed when a source page cannot be written", fn() {
        // Arrange
        let directory = output_path("html_page_blocked")
        let page_path =
          directory
          <> "/files/test/coverage_fixtures/coverage_fixture_ffi.erl.html"
        let _ = write(directory <> "/keep.txt", "")
        let _ = change_mode(directory, 0o555)
        let result =
          measure_classify(fixture_config() |> set_html_path(directory))

        // Act
        let _ = change_mode(directory, 0o755)

        // Assert
        result
        |> should
        |> match_equal(Error(HtmlWriteFailed(page_path, NotFound(page_path))))
        |> require_match("expected HtmlWriteFailed for the page")
      }),
      it("delete a page from an earlier run", fn() {
        // Arrange
        let directory = output_path("html_stale")
        let stale_page = directory <> "/files/src/removed.gleam.html"
        let _ = write(stale_page, "stale")
        let _ = measure_classify(fixture_config() |> set_html_path(directory))

        // Act
        let actual_value = read(stale_page)

        // Assert
        actual_value
        |> should
        |> match_equal(Error(NotFound(stale_page)))
        |> require_match("expected the stale page to be deleted")
      }),
      it("keep other files in the HTML directory", fn() {
        // Arrange
        let directory = output_path("html_own_file")
        let own_file = directory <> "/notes.txt"
        let _ = write(directory <> "/files/src/removed.gleam.html", "stale")
        let _ = write(own_file, "mine")
        let _ = measure_classify(fixture_config() |> set_html_path(directory))

        // Act
        let actual_value = read(own_file)

        // Assert
        actual_value
        |> should
        |> match_equal(Ok("mine"))
        |> require_match("expected the user's own file to stay")
      }),
      it("return HtmlDeleteFailed when old pages cannot be deleted", fn() {
        // Arrange
        let directory = output_path("html_delete_blocked")
        let files_path = directory <> "/files"
        let locked = files_path <> "/locked"
        let _ = write(locked <> "/page.html", "stale")
        let _ = change_mode(locked, 0o555)
        let result =
          measure_classify(fixture_config() |> set_html_path(directory))

        // Act
        let _ = change_mode(locked, 0o755)

        // Assert
        result
        |> should
        |> match_equal(
          Error(HtmlDeleteFailed(
            files_path,
            FileSystemError(files_path, "eexist"),
          )),
        )
        |> require_match("expected HtmlDeleteFailed")
      }),
      it(
        "return HtmlSourceReadFailed when a source file cannot be read at finish",
        fn() {
          // Arrange
          let source_directory = project("html_unreadable")
          add_source(
            source_directory,
            "api_html_plain.erl",
            "-module(api_html_plain).\n-export([one/0]).\none() -> 1.\n",
          )
          compile_source(source_directory, "api_html_plain.erl", "debug_info")
          let config =
            project_config(source_directory) |> set_html_path("build/html")

          // Act
          let actual_value = measure_unreadable_html(config, source_directory)

          // Assert
          actual_value
          |> should
          |> match_equal(
            Error(HtmlSourceReadFailed(
              "test/../build/coverage/projects/html_unreadable/src/api_html_plain.erl",
              PermissionDenied(
                "test/../build/coverage/projects/html_unreadable/src/api_html_plain.erl",
              ),
            )),
          )
          |> require_match("expected HtmlSourceReadFailed")
        },
      ),
      it("write the combined HTML page with a section per file", fn() {
        // Arrange
        let path = output_path("html_file") <> "/all.html"
        let _ = measure_classify(fixture_config() |> set_html_file(path))

        // Act
        let actual_value =
          read(path)
          |> result.map(contains(_, deep_section_start()))

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(True))
        |> require_match("expected the combined page with the deep section")
      }),
      it("write the HTML directory and the combined page together", fn() {
        // Arrange
        let directory = output_path("html_both")
        let _ =
          measure_classify(
            fixture_config()
            |> set_html_path(directory <> "/html")
            |> set_html_file(directory <> "/all.html"),
          )

        // Act
        let actual_value = #(
          is_ok(read(directory <> "/html/index.html")),
          is_ok(read(directory <> "/all.html")),
        )

        // Assert
        actual_value
        |> should
        |> match_equal(#(True, True))
        |> require_match("expected the index and the combined page")
      }),
      it(
        "return HtmlFileWriteFailed when the combined page path is a directory",
        fn() {
          // Act
          let actual_value =
            measure_classify(fixture_config() |> set_html_file("test"))

          // Assert
          actual_value
          |> should
          |> match_equal(
            Error(HtmlFileWriteFailed("test", IsDirectory("test"))),
          )
          |> require_match("expected HtmlFileWriteFailed")
        },
      ),
      it(
        "return HtmlFileSourceReadFailed when a source file cannot be read for the combined page",
        fn() {
          // Arrange
          let source_directory = project("html_file_unreadable")
          add_source(
            source_directory,
            "api_html_file_plain.erl",
            "-module(api_html_file_plain).\n-export([one/0]).\none() -> 1.\n",
          )
          compile_source(
            source_directory,
            "api_html_file_plain.erl",
            "debug_info",
          )
          let config =
            project_config(source_directory)
            |> set_html_file("build/all.html")

          // Act
          let actual_value =
            measure_unreadable_html_file(config, source_directory)

          // Assert
          actual_value
          |> should
          |> match_equal(
            Error(HtmlFileSourceReadFailed(
              "test/../build/coverage/projects/html_file_unreadable/src/api_html_file_plain.erl",
              PermissionDenied(
                "test/../build/coverage/projects/html_file_unreadable/src/api_html_file_plain.erl",
              ),
            )),
          )
          |> require_match("expected HtmlFileSourceReadFailed")
        },
      ),
    ]),

    group("validate_minimum", [
      it("passes when no minimum is set", fn() {
        // Act
        let actual_value =
          validate_minimum(
            config: coverage.new(),
            report: report_with_counts(1, 10),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(Nil))
        |> require_match("expected Ok without a minimum")
      }),
      it("passes when coverage equals the minimum exactly", fn() {
        // Act
        let actual_value =
          validate_minimum(
            config: coverage.new() |> set_minimum_percent(80.0),
            report: report_with_counts(4, 5),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(Nil))
        |> require_match("expected 80.0% to pass a minimum of 80.0")
      }),
      it("fails when coverage is just below the minimum", fn() {
        // Act
        let actual_value =
          validate_minimum(
            config: coverage.new() |> set_minimum_percent(80.0),
            report: report_with_counts(1999, 2500),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(
          Error(BelowMinimumPercent(
            hit: 1999,
            total: 2500,
            minimum_percent: 80.0,
            lines_needed: 2000,
          )),
        )
        |> require_match("expected 79.96% to fail a minimum of 80.0")
      }),
      it("rounds the minimum to one decimal place", fn() {
        // Act
        let actual_value =
          validate_minimum(
            config: coverage.new() |> set_minimum_percent(72.56),
            report: report_with_counts(725, 1000),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(
          Error(BelowMinimumPercent(
            hit: 725,
            total: 1000,
            minimum_percent: 72.6,
            lines_needed: 726,
          )),
        )
        |> require_match("expected the minimum 72.56 to round to 72.6")
      }),
      it("passes when there are no executable lines", fn() {
        // Act
        let actual_value =
          validate_minimum(
            config: coverage.new() |> set_minimum_percent(80.0),
            report: report.new([]),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(Nil))
        |> require_match("expected Ok with no executable lines")
      }),
      it("returns InvalidMinimumPercent for a minimum out of range", fn() {
        // Act
        let actual_value =
          validate_minimum(
            config: coverage.new() |> set_minimum_percent(120.0),
            report: report_with_counts(1, 1),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(Error(InvalidMinimumPercent(120.0)))
        |> require_match("expected InvalidMinimumPercent")
      }),
    ]),
  ])
}

fn fixture_config() {
  coverage.new()
  |> set_source_directory("test/coverage_fixtures")
  |> omit_lcov()
}

/// The start error, or a message when start unexpectedly succeeded.
fn start_error(
  result: Result(CoverageSession, CoverageError),
) -> Result(CoverageError, String) {
  case result {
    Error(error) -> Ok(error)
    Ok(_) -> Error("expected start to fail")
  }
}

/// Every file of a report as `#(source_path, lines)`.
fn file_lines(
  coverage_report: CoverageReport,
) -> List(#(String, List(LineCoverage))) {
  map(files(coverage_report), fn(file) { #(get_source_path(file), lines(file)) })
}

/// Lines 1..total, where the first `hit` lines ran once.
fn report_with_counts(hit: Int, total: Int) -> CoverageReport {
  report.new([
    report.file("src/app/cart.gleam", counted_lines(1, total, hit, [])),
  ])
}

fn counted_lines(
  line: Int,
  total: Int,
  hit: Int,
  accumulated: List(LineCoverage),
) -> List(LineCoverage) {
  case line > total {
    True -> reverse(accumulated)
    False -> {
      let calls = count_calls(line, hit)
      counted_lines(line + 1, total, hit, [
        LineCoverage(line: line, calls: calls),
        ..accumulated
      ])
    }
  }
}

/// The Cobertura timestamp is the time of the run, so replace its value
/// with `T` before comparing.
fn without_timestamp(xml: String) -> String {
  case split_once(xml, " timestamp=\"") {
    Ok(#(before, after)) -> replace_timestamp(after, before, xml)
    Error(Nil) -> xml
  }
}

fn fixture_json() {
  concat([
    "{\"version\":1,\"files\":[",
    "{\"path\":\"test/coverage_fixtures/coverage_fixture_ffi.erl\",\"lines_hit\":0,\"lines_total\":1,\"percent\":0.0,\"missing\":[{\"first\":6,\"last\":6}],\"ignored\":[]},",
    "{\"path\":\"test/coverage_fixtures/nested/deep.gleam\",\"lines_hit\":0,\"lines_total\":1,\"percent\":0.0,\"missing\":[{\"first\":4,\"last\":4}],\"ignored\":[]},",
    "{\"path\":\"test/coverage_fixtures/sample.gleam\",\"lines_hit\":2,\"lines_total\":4,\"percent\":50.0,\"missing\":[{\"first\":9,\"last\":9},{\"first\":14,\"last\":14}],\"ignored\":[]}],",
    "\"excluded_files\":[],",
    "\"total\":{\"lines_hit\":2,\"lines_total\":6,\"percent\":33.3},",
    "\"minimum_percent\":10.0,\"minimum_percent_per_file\":5.0}\n",
  ])
}

fn fixture_cobertura() {
  concat([
    "<?xml version=\"1.0\" ?>\n",
    "<!DOCTYPE coverage SYSTEM \"http://cobertura.sourceforge.net/xml/coverage-04.dtd\">\n",
    "<coverage line-rate=\"0.3333\" branch-rate=\"0\" lines-covered=\"2\" lines-valid=\"6\" branches-covered=\"0\" branches-valid=\"0\" complexity=\"0\" version=\"dream_test\" timestamp=\"T\">\n",
    "  <sources>\n",
    "    <source>.</source>\n",
    "  </sources>\n",
    "  <packages>\n",
    "    <package name=\"test.coverage_fixtures\" line-rate=\"0.4000\" branch-rate=\"0\" complexity=\"0\">\n",
    "      <classes>\n",
    "        <class name=\"coverage_fixture_ffi.erl\" filename=\"test/coverage_fixtures/coverage_fixture_ffi.erl\" line-rate=\"0.0000\" branch-rate=\"0\" complexity=\"0\">\n",
    "          <methods/>\n",
    "          <lines>\n",
    "            <line number=\"6\" hits=\"0\"/>\n",
    "          </lines>\n",
    "        </class>\n",
    "        <class name=\"sample.gleam\" filename=\"test/coverage_fixtures/sample.gleam\" line-rate=\"0.5000\" branch-rate=\"0\" complexity=\"0\">\n",
    "          <methods/>\n",
    "          <lines>\n",
    "            <line number=\"7\" hits=\"1\"/>\n",
    "            <line number=\"8\" hits=\"1\"/>\n",
    "            <line number=\"9\" hits=\"0\"/>\n",
    "            <line number=\"14\" hits=\"0\"/>\n",
    "          </lines>\n",
    "        </class>\n",
    "      </classes>\n",
    "    </package>\n",
    "    <package name=\"test.coverage_fixtures.nested\" line-rate=\"0.0000\" branch-rate=\"0\" complexity=\"0\">\n",
    "      <classes>\n",
    "        <class name=\"deep.gleam\" filename=\"test/coverage_fixtures/nested/deep.gleam\" line-rate=\"0.0000\" branch-rate=\"0\" complexity=\"0\">\n",
    "          <methods/>\n",
    "          <lines>\n",
    "            <line number=\"4\" hits=\"0\"/>\n",
    "          </lines>\n",
    "        </class>\n",
    "      </classes>\n",
    "    </package>\n",
    "  </packages>\n",
    "</coverage>\n",
  ])
}

fn fixture_markdown() {
  concat([
    "## Coverage\n\n",
    "| File | Lines | Cover | Missing | Excluded |\n",
    "| --- | ---: | ---: | --- | --- |\n",
    "| test/coverage\\_fixtures/coverage\\_fixture\\_ffi.erl | 0/1 | 0.0% | 6 |  |\n",
    "| test/coverage\\_fixtures/nested/deep.gleam | 0/1 | 0.0% | 4 |  |\n",
    "| test/coverage\\_fixtures/sample.gleam | 2/4 | 50.0% | 9, 14 |  |\n",
    "| Total | 2/6 | 33.3% |  |  |\n",
  ])
}

/// The text after `<body>` of an HTML page.
fn html_body(page: String) -> String {
  case split_once(page, "<body>\n") {
    Ok(#(_, rest)) -> rest
    Error(Nil) -> page
  }
}

fn fixture_deep_page_body() {
  concat([
    "<p><a href=\"../../../../index.html\">All files</a></p>\n",
    "<h1>test/coverage_fixtures/nested/deep.gleam</h1>\n",
    "<p>Lines: 0/1. Cover: <span class=\"low\">0.0%</span>.</p>\n",
    "<table class=\"source\">\n",
    "<thead><tr><th class=\"number\">Line</th><th class=\"number\">Hits</th><th>Source</th></tr></thead>\n",
    "<tbody>\n",
    "<tr class=\"not-executable\"><td class=\"number\">1</td><td class=\"number\"></td><td>//// Fixture for the coverage tests: a nested module (`nested@deep`).</td></tr>\n",
    "<tr class=\"not-executable\"><td class=\"number\">2</td><td class=\"number\"></td><td></td></tr>\n",
    "<tr class=\"not-executable\"><td class=\"number\">3</td><td class=\"number\"></td><td>pub fn answer() -&gt; Int {</td></tr>\n",
    "<tr class=\"missed\"><td class=\"number\">4</td><td class=\"number\">0</td><td>  42</td></tr>\n",
    "<tr class=\"not-executable\"><td class=\"number\">5</td><td class=\"number\"></td><td>}</td></tr>\n",
    "</tbody>\n",
    "</table>\n",
    "</body>\n",
    "</html>\n",
  ])
}

/// The start of the section of nested/deep.gleam on the combined page.
fn deep_section_start() {
  concat([
    "<section id=\"file-test~2Fcoverage_fixtures~2Fnested~2Fdeep.gleam\">\n",
    "<h2>test/coverage_fixtures/nested/deep.gleam</h2>\n",
    "<p>Lines: 0/1. Cover: <span class=\"low\">0.0%</span>.</p>\n",
  ])
}

fn is_ok(value: Result(a, b)) -> Bool {
  result.is_ok(value)
}

/// Set the permission bits of a file or folder, for tests that need a
/// folder that cannot be changed.
@external(erlang, "file", "change_mode")
fn change_mode(path: String, mode: Int) -> Dynamic

fn output_path(name: String) -> String {
  "test/tmp/coverage_api_test/" <> unique_name() <> "_" <> name
}

fn measure_classify(
  config: CoverageConfig,
) -> Result(CoverageReport, CoverageError) {
  with_fixture_lock(fn() {
    case start(config) {
      Ok(session) -> {
        let _ = classify(1)
        finish(session)
      }
      Error(error) -> Error(error)
    }
  })
}

fn get_classification_lines() {
  case measure_classify(fixture_config()) {
    Ok(coverage_report) -> Ok(file_lines(coverage_report))
    other -> Error(other)
  }
}

fn measure_answer(config: CoverageConfig) {
  case start(config) {
    Ok(session) -> {
      let _ = answer()
      finish(session)
    }
    Error(error) -> Error(error)
  }
}

fn measure_unreadable_html(config: CoverageConfig, source_directory: String) {
  case start(config) {
    Ok(session) -> {
      make_unreadable(source_directory, "api_html_plain.erl")
      finish(session)
    }
    Error(error) -> Error(error)
  }
}

fn measure_unreadable_html_file(
  config: CoverageConfig,
  source_directory: String,
) {
  case start(config) {
    Ok(session) -> {
      make_unreadable(source_directory, "api_html_file_plain.erl")
      finish(session)
    }
    Error(error) -> Error(error)
  }
}

fn count_calls(line: Int, hit: Int) {
  case line <= hit {
    True -> 1
    False -> 0
  }
}

fn replace_timestamp(after: String, before: String, xml: String) {
  case split_once(after, "\"") {
    Ok(#(_, rest)) -> before <> " timestamp=\"T\"" <> rest
    Error(Nil) -> xml
  }
}
