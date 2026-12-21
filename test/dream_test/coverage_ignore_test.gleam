//// Black-box tests of the coverage:ignore markers.
////
//// Each test that writes files gets its own project with a module named
//// `ignore_<n>` (see `coverage_project_support.new_marked_project`).

import coverage_ignore_fixtures/ignored
import dream_test/coverage.{
  type CoverageConfig, type CoverageError, IgnoreEndWithoutStart,
  IgnoreFunctionWithoutFunction, IgnoreLineWithoutCode, IgnoreStartWithoutEnd,
  NestedIgnoreStart, SourceReadFailed, add_lcov_source, new, omit_lcov,
  set_lcov_path, set_minimum_percent, set_source_directory, start,
  validate_minimum,
}
import dream_test/coverage_project_support.{
  type MarkedProject, add_marked_module, add_project_file, from_project,
  make_unreadable, measure, new_marked_project, to_project, with_fixture_lock,
}
import dream_test/coverage_reports/report.{
  type CoverageReport, type LineCoverage, files, get_source_path,
}
import dream_test/file.{type FileError, PermissionDenied, read}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, group, it}
import gleam/int.{to_string}
import gleam/list.{each, find, length}
import gleam/result.{map_error}
import gleam/string.{concat, join}

pub fn tests() {
  describe("coverage:ignore markers", [
    group("ignoring", [
      it("measures every executable line when there is no marker", fn() {
        // Act
        let actual_value =
          marked_module(plain_body())
          |> marked_line_numbers()

        // Assert
        actual_value
        |> should
        |> match_equal(Ok([5, 6, 7, 8]))
        |> require_match("expected lines 5 to 8")
      }),
      it("leaves out the next code line after a %% coverage:ignore", fn() {
        // Act
        let actual_value =
          marked_module(line_marker_body())
          |> marked_line_numbers()

        // Assert
        actual_value
        |> should
        |> match_equal(Ok([5, 8, 9]))
        |> require_match("expected line 7 to be ignored")
      }),
      it(
        "skips blank and comment lines after a % coverage:ignore with text",
        fn() {
          // Act
          let actual_value =
            marked_module([
              "    First = Number + 1,",
              "    % coverage:ignore\tonly for old callers",
              "",
              "    % a comment that is not a marker",
              "    Second = First + 1,",
              "    Third = Second + 1,",
              "    Third.",
            ])
            |> marked_line_numbers()

          // Assert
          actual_value
          |> should
          |> match_equal(Ok([5, 10, 11]))
          |> require_match("expected line 9 to be ignored")
        },
      ),
      it("leaves out every line from ignore-start to ignore-end", fn() {
        // Act
        let actual_value =
          marked_module([
            "    First = Number + 1,",
            "    %% coverage:ignore-start debug only",
            "    Second = First + 1,",
            "    %% coverage:ignore",
            "    Third = Second + 1,",
            "    %% coverage:ignore-end",
            "    Third.",
          ])
          |> marked_line_numbers()

        // Assert
        actual_value
        |> should
        |> match_equal(Ok([5, 11]))
        |> require_match("expected lines 7 and 9 to be ignored")
      }),
      it("reads // markers in a measured Gleam file", fn() {
        // Act
        let actual_value = get_measured_fixture_lines()

        // Assert
        actual_value
        |> should
        |> match_equal(Ok([6, 7, 10]))
        |> require_match("expected lines 9 and 16 to be ignored")
      }),
    ]),
    group("ignoring functions", [
      it("ignores every clause of an Erlang function and its -spec", fn() {
        // Act
        let actual_value =
          [
            "-module(marked).",
            "-export([run/1, skipped/1, after_skipped/1]).",
            "",
            "run(Number) ->",
            "    Number + 1.",
            "",
            "%% coverage:ignore-function only old callers use it",
            "-spec skipped(integer()) -> integer().",
            "skipped(0) ->",
            "    0;",
            "skipped(Number) ->",
            "    Number - 1.",
            "",
            "after_skipped(Number) ->",
            "    Number * 2.",
            "",
          ]
          |> join("\n")
          |> marked_line_numbers()

        // Assert
        actual_value
        |> should
        |> match_equal(Ok([5, 15]))
        |> require_match("expected lines 7 to 12 to be ignored")
      }),
      it("ignores a Gleam function with a doc comment and an attribute", fn() {
        // Act
        let actual_value = get_function_line_numbers()

        // Assert
        actual_value
        |> should
        |> match_equal(Ok([16]))
        |> require_match("expected lines 5 to 13 to be ignored")
      }),
      it("skips braces in Gleam strings and comments and nested braces", fn() {
        // Act
        let observed_value =
          outside_lines_left(outside_path(), [
            "// coverage:ignore-function braces in strings and comments",
            "/// Doc comment.",
            "@internal",
            "pub fn tricky(value: String) -> fn(Int) -> #(Int, option.Option(String)) {",
            "  // a } in a comment",
            "  let text = \"a } \\\" {",
            "b\"",
            "\tfn(number) { #(number, option.Some(text <> value)) }",
            "}",
            "",
            "pub fn after_tricky() {",
            "  1",
            "}",
          ])
        // Assert
        observed_value
        |> should
        |> match_equal(Ok([10, 11, 12, 13]))
        |> require_match("expected lines 1 to 9 to be ignored")
      }),
      it("ends an external Gleam function before the next declaration", fn() {
        // Act
        let actual_value =
          outside_lines_left(outside_path(), [
            "// coverage:ignore-function",
            "@external(erlang, \"outside_ffi\", \"now\")",
            "fn now() -> Int",
            "",
            "pub fn run_now() {",
            "  now()",
            "}",
          ])

        // Assert
        actual_value
        |> should
        |> match_equal(Ok([4, 5, 6, 7]))
        |> require_match("expected lines 1 to 3 to be ignored")
      }),
      it("ends an external Gleam function before the next attribute", fn() {
        // Act
        let actual_value =
          outside_lines_left(outside_path(), [
            "// coverage:ignore-function",
            "@external(erlang, \"outside_ffi\", \"now\")",
            "pub fn now() -> Int",
            "",
            "@external(erlang, \"outside_ffi\", \"later\")",
            "pub fn later() -> Int",
          ])

        // Assert
        actual_value
        |> should
        |> match_equal(Ok([4, 5, 6]))
        |> require_match("expected lines 1 to 3 to be ignored")
      }),
      it("skips Erlang strings, atoms, characters and inner dots", fn() {
        // Act
        let actual_value =
          outside_lines_left(outside_erlang_path(), [
            "-module(outside).",
            "%% coverage:ignore-function",
            "-spec 'odd name'(term()) -> term().",
            "'odd name'($.) ->",
            "    {\"a. b\", 'x. y'};",
            "'odd name'($\\.) ->",
            "    next@fun(1.5) + R#r.f;",
            "'odd name'(_) -> $",
            ". % the dot on this line ends the function",
            "next@fun(Number) -> Number.",
          ])

        // Assert
        actual_value
        |> should
        |> match_equal(Ok([1, 10]))
        |> require_match("expected lines 2 to 9 to be ignored")
      }),
      it(
        "skips quotes, dots and percents in Erlang triple-quoted strings",
        fn() {
          // Act
          let observed_value =
            outside_lines_left(outside_erlang_path(), [
              "-module(outside).",
              "%% coverage:ignore-function",
              "quoted() ->",
              "    \"\"\"",
              "    He said \"stop. now\" % not a comment {",
              "    \"\"\".",
              "after_quoted() -> ok.",
            ])
          // Assert
          observed_value
          |> should
          |> match_equal(Ok([1, 7]))
          |> require_match("expected lines 2 to 6 to be ignored")
        },
      ),
      it("skips dots and quotes in Erlang sigils", fn() {
        // Act
        let actual_value =
          outside_lines_left(outside_erlang_path(), [
            "-module(outside).",
            "%% coverage:ignore-function",
            "sigils() ->",
            "    {~\"a. \\\" b\", ~s(c. d), ~B\"\"\"",
            "     x \"\". y",
            "     \"\"\"}.",
            "after_sigils() -> ok.",
          ])

        // Assert
        actual_value
        |> should
        |> match_equal(Ok([1, 7]))
        |> require_match("expected lines 2 to 6 to be ignored")
      }),
      it(
        "ignores an Erlang function that ends the file without a newline",
        fn() {
          // Act
          let actual_value =
            outside_lines_left(outside_erlang_path(), [
              "-module(outside).",
              "first() -> ok.",
              "%% coverage:ignore-function",
              "last() -> ok.",
            ])

          // Assert
          actual_value
          |> should
          |> match_equal(Ok([1, 2]))
          |> require_match("expected lines 3 and 4 to be ignored")
        },
      ),
      it("skips braces and backslashes in Gleam strings", fn() {
        // Act
        let observed_value =
          outside_lines_left(outside_path(), [
            "// coverage:ignore-function",
            "pub fn slash() -> String {",
            "  \"\\\\\" <> \"{\"",
            "}",
            "",
            "pub fn after_slash() {",
            "  1",
            "}",
          ])
        // Assert
        observed_value
        |> should
        |> match_equal(Ok([5, 6, 7, 8]))
        |> require_match("expected lines 1 to 4 to be ignored")
      }),
    ]),
    group("merged LCOV and output", [
      it("drops merged counts on an ignored line", fn() {
        // Act
        let actual_value =
          file_lines(
            merge_config,
            marked_module(line_marker_body()),
            [
              #(
                "merge.info",
                "SF:src/marked.erl\nDA:5,2\nDA:7,4\nend_of_record\n",
              ),
            ],
            marked_path(),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(
          Ok([
            report.LineCoverage(line: 5, calls: 2),
            report.LineCoverage(line: 8, calls: 0),
            report.LineCoverage(line: 9, calls: 0),
          ]),
        )
        |> require_match("expected the count on line 7 to be dropped")
      }),
      it("reads markers in a file that only merged LCOV covers", fn() {
        // Act
        let actual_value =
          file_lines(
            merge_config,
            marked_module(plain_body()),
            [
              #(outside_path(), outside_source("// coverage:ignore")),
              #(
                "merge.info",
                "SF:lib/outside.gleam\nDA:1,1\nDA:3,0\nend_of_record\n",
              ),
            ],
            outside_path(),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(Ok([report.LineCoverage(line: 1, calls: 1)]))
        |> require_match("expected line 3 of lib/outside.gleam to be ignored")
      }),
      it("leaves ignored lines out of the LCOV file", fn() {
        // Arrange
        let project = new_marked_project("ignore")
        let lcov_path = project.root <> "/ignored.info"

        // Act
        let actual_value = read_marked_lcov(project, lcov_path)

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(
          "TN:\nSF:src/marked.erl\nDA:5,0\nDA:8,0\nDA:9,0\nLF:3\nLH:0\nend_of_record\n",
        ))
        |> require_match("expected no DA line for line 7")
      }),
      it("leaves ignored lines out of the minimum", fn() {
        // Arrange
        let project = new_marked_project("ignore")
        let config = merge_config(project) |> set_minimum_percent(100.0)

        // Act
        let actual_value = validate_marked_minimum(project, config)

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(Ok(Nil)))
        |> require_match("expected 100% with line 7 ignored")
      }),
    ]),
    group("errors", [
      it("returns IgnoreStartWithoutEnd for a block with no end", fn() {
        // Act
        let actual_value =
          marked_module([
            "    First = Number + 1,",
            "    %% coverage:ignore-start",
            "    First.",
          ])
          |> measure_error(project_config, _, [])

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(IgnoreStartWithoutEnd("src/marked.erl", 6)))
        |> require_match("expected IgnoreStartWithoutEnd at line 6")
      }),
      it("returns IgnoreEndWithoutStart for an end with no block", fn() {
        // Act
        let actual_value =
          marked_module([
            "    First = Number + 1,",
            "    %% coverage:ignore-end",
            "    First.",
          ])
          |> measure_error(project_config, _, [])

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(IgnoreEndWithoutStart("src/marked.erl", 6)))
        |> require_match("expected IgnoreEndWithoutStart at line 6")
      }),
      it("returns NestedIgnoreStart for a start inside a block", fn() {
        // Act
        let actual_value =
          marked_module([
            "    First = Number + 1,",
            "    %% coverage:ignore-start",
            "    Second = First + 1,",
            "    %% coverage:ignore-start",
            "    Second.",
            "    %% coverage:ignore-end",
          ])
          |> measure_error(project_config, _, [])

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(NestedIgnoreStart("src/marked.erl", 8, 6)))
        |> require_match("expected NestedIgnoreStart at line 8")
      }),
      it(
        "returns a marker error from a file that only merged LCOV covers",
        fn() {
          // Act
          let actual_value =
            measure_error(merge_config, marked_module(plain_body()), [
              #(outside_path(), outside_source("// coverage:ignore-end")),
              #("merge.info", "SF:lib/outside.gleam\nDA:1,1\nend_of_record\n"),
            ])

          // Assert
          actual_value
          |> should
          |> match_equal(Ok(IgnoreEndWithoutStart("lib/outside.gleam", 2)))
          |> require_match(
            "expected IgnoreEndWithoutStart in lib/outside.gleam",
          )
        },
      ),
      it("returns IgnoreLineWithoutCode when the file ends first", fn() {
        // Act
        let actual_value =
          outside_error(outside_path(), [
            "pub fn run() {",
            "  1",
            "}",
            "// coverage:ignore",
            "",
          ])

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(IgnoreLineWithoutCode(outside_path(), 4)))
        |> require_match("expected IgnoreLineWithoutCode at line 4")
      }),
      it(
        "returns IgnoreLineWithoutCode when another ignore marker follows",
        fn() {
          // Act
          let actual_value =
            outside_error(outside_path(), [
              "pub fn run() {",
              "  // coverage:ignore",
              "  // coverage:ignore second",
              "  1",
              "}",
            ])

          // Assert
          actual_value
          |> should
          |> match_equal(Ok(IgnoreLineWithoutCode(outside_path(), 2)))
          |> require_match("expected IgnoreLineWithoutCode at line 2")
        },
      ),
      it(
        "returns IgnoreLineWithoutCode when an ignore-start marker follows",
        fn() {
          // Act
          let actual_value =
            outside_error(outside_path(), [
              "pub fn run() {",
              "  // coverage:ignore",
              "  // coverage:ignore-start",
              "  1",
              "  // coverage:ignore-end",
              "}",
            ])

          // Assert
          actual_value
          |> should
          |> match_equal(Ok(IgnoreLineWithoutCode(outside_path(), 2)))
          |> require_match("expected IgnoreLineWithoutCode at line 2")
        },
      ),
      it(
        "returns IgnoreLineWithoutCode when an ignore-function marker follows",
        fn() {
          // Act
          let actual_value =
            outside_error(outside_path(), [
              "// coverage:ignore",
              "// coverage:ignore-function",
              "pub fn run() {",
              "  1",
              "}",
            ])

          // Assert
          actual_value
          |> should
          |> match_equal(Ok(IgnoreLineWithoutCode(outside_path(), 1)))
          |> require_match("expected IgnoreLineWithoutCode at line 1")
        },
      ),
      it("returns IgnoreLineWithoutCode in an .erl file", fn() {
        // Act
        let actual_value =
          marked_module([
            "    First = Number + 1,",
            "    First.",
            "%% coverage:ignore",
          ])
          |> measure_error(project_config, _, [])

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(IgnoreLineWithoutCode("src/marked.erl", 7)))
        |> require_match("expected IgnoreLineWithoutCode at line 7")
      }),
      it("returns IgnoreFunctionWithoutFunction above a Gleam constant", fn() {
        // Act
        let actual_value =
          outside_error(outside_path(), [
            "pub fn run() {",
            "  1",
            "}",
            "// coverage:ignore-function",
            "pub const limit = 10",
          ])

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(IgnoreFunctionWithoutFunction(outside_path(), 4)))
        |> require_match("expected IgnoreFunctionWithoutFunction at line 4")
      }),
      it(
        "returns IgnoreFunctionWithoutFunction when only a comment follows",
        fn() {
          // Act
          let actual_value =
            outside_error(outside_path(), [
              "pub fn run() {",
              "  1",
              "}",
              "// coverage:ignore-function",
              "// nothing follows",
            ])

          // Assert
          actual_value
          |> should
          |> match_equal(Ok(IgnoreFunctionWithoutFunction(outside_path(), 4)))
          |> require_match("expected IgnoreFunctionWithoutFunction at line 4")
        },
      ),
      it(
        "returns IgnoreFunctionWithoutFunction when the parameters never close",
        fn() {
          // Act
          let observed_value =
            outside_error(outside_path(), [
              "// coverage:ignore-function",
              "pub fn broken(",
            ])
          // Assert
          observed_value
          |> should
          |> match_equal(Ok(IgnoreFunctionWithoutFunction(outside_path(), 1)))
          |> require_match("expected IgnoreFunctionWithoutFunction at line 1")
        },
      ),
      it(
        "returns IgnoreFunctionWithoutFunction when a string never closes",
        fn() {
          // Act
          let observed_value =
            outside_error(outside_path(), [
              "// coverage:ignore-function",
              "pub fn broken() {",
              "  \"never closed",
            ])
          // Assert
          observed_value
          |> should
          |> match_equal(Ok(IgnoreFunctionWithoutFunction(outside_path(), 1)))
          |> require_match("expected IgnoreFunctionWithoutFunction at line 1")
        },
      ),
      it(
        "returns IgnoreFunctionWithoutFunction above an Erlang attribute only",
        fn() {
          // Act
          let actual_value =
            outside_error(outside_erlang_path(), [
              "-module(outside).",
              "%% coverage:ignore-function",
              "-define(LIMIT, 10).",
            ])

          // Assert
          actual_value
          |> should
          |> match_equal(
            Ok(IgnoreFunctionWithoutFunction(outside_erlang_path(), 2)),
          )
          |> require_match("expected IgnoreFunctionWithoutFunction at line 2")
        },
      ),
      it(
        "returns IgnoreFunctionWithoutFunction when an Erlang function never ends",
        fn() {
          // Act
          let actual_value =
            outside_error(outside_erlang_path(), [
              "-module(outside).",
              "%% coverage:ignore-function",
              "broken() ->",
              "    ok",
            ])

          // Assert
          actual_value
          |> should
          |> match_equal(
            Ok(IgnoreFunctionWithoutFunction(outside_erlang_path(), 2)),
          )
          |> require_match("expected IgnoreFunctionWithoutFunction at line 2")
        },
      ),
      it(
        "returns IgnoreFunctionWithoutFunction when an Erlang triple-quoted string never closes",
        fn() {
          // Act
          let actual_value =
            outside_error(outside_erlang_path(), [
              "-module(outside).",
              "%% coverage:ignore-function",
              "broken() ->",
              "    \"\"\"",
              "    text.",
              "    \"\".",
            ])

          // Assert
          actual_value
          |> should
          |> match_equal(
            Ok(IgnoreFunctionWithoutFunction(outside_erlang_path(), 2)),
          )
          |> require_match("expected IgnoreFunctionWithoutFunction at line 2")
        },
      ),
      it("returns SourceReadFailed when a source file cannot be read", fn() {
        // Arrange
        let project = new_marked_project("ignore")
        add_marked_module(project, marked_module(plain_body()))
        make_unreadable(project.source_directory, project.module <> ".erl")

        // Act
        let actual_value = get_invalid_marker_error(project)

        // Assert
        actual_value
        |> should
        |> match_equal(
          Ok(SourceReadFailed(
            "src/marked.erl",
            PermissionDenied("src/marked.erl"),
          )),
        )
        |> require_match("expected SourceReadFailed")
      }),
    ]),
  ])
}

/// The error with the short paths in place of the project's own paths.
fn error_from_project(
  project: MarkedProject,
  error: CoverageError,
) -> CoverageError {
  case error {
    IgnoreStartWithoutEnd(source_path, line) ->
      IgnoreStartWithoutEnd(from_project(project, source_path), line)
    IgnoreEndWithoutStart(source_path, line) ->
      IgnoreEndWithoutStart(from_project(project, source_path), line)
    NestedIgnoreStart(source_path, line, open_line) ->
      NestedIgnoreStart(from_project(project, source_path), line, open_line)
    IgnoreFunctionWithoutFunction(source_path, line) ->
      IgnoreFunctionWithoutFunction(from_project(project, source_path), line)
    IgnoreLineWithoutCode(source_path, line) ->
      IgnoreLineWithoutCode(from_project(project, source_path), line)
    SourceReadFailed(path, file_error) ->
      SourceReadFailed(
        from_project(project, path),
        file_error_from_project(project, file_error),
      )
    other -> other
  }
}

fn file_error_from_project(
  project: MarkedProject,
  error: FileError,
) -> FileError {
  case error {
    PermissionDenied(path) -> PermissionDenied(from_project(project, path))
    other -> other
  }
}

/// The settings for a project: its source directory, no LCOV file.
fn project_config(project: MarkedProject) -> CoverageConfig {
  new()
  |> set_source_directory(project.source_directory)
  |> omit_lcov()
}

/// The project settings, merging the project's merge.info.
fn merge_config(project: MarkedProject) -> CoverageConfig {
  project_config(project)
  |> add_lcov_source(project.root <> "/merge.info")
}

fn ignore_fixture_config() -> CoverageConfig {
  new()
  |> set_source_directory("test/coverage_ignore_fixtures")
  |> omit_lcov()
}

fn marked_path() -> String {
  "src/marked.erl"
}

fn outside_path() -> String {
  "lib/outside.gleam"
}

/// An Erlang module whose body is `body`, from line 5 on.
fn marked_module(body: List(String)) -> String {
  ["-module(marked).", "-export([run/1]).", "", "run(Number) ->", ..body]
  |> join("\n")
  |> string.append("\n")
}

/// Executable lines 5, 6, 7 and 8, and no markers.
fn plain_body() -> List(String) {
  [
    "    First = Number + 1,",
    "    Second = First + 1,",
    "    Third = Second + 1,",
    "    Third.",
  ]
}

/// Line 7 is ignored. Executable lines 5, 8 and 9 are left.
fn line_marker_body() -> List(String) {
  [
    "    First = Number + 1,",
    "    %% coverage:ignore",
    "    Second = First + 1,",
    "    Third = Second + 1,",
    "    Third.",
  ]
}

/// A Gleam file with an ignore marker on line 2 and code on lines 1 and 3.
fn outside_source(marker: String) -> String {
  "pub fn run() {\n  " <> marker <> "\n  helper()\n}\n"
}

/// Create a project with src/marked.erl, write the files in `extra_files`,
/// and measure with the settings that `settings` gives.
fn measure_marked(
  project: MarkedProject,
  settings: fn(MarkedProject) -> CoverageConfig,
  source: String,
  extra_files: List(#(String, String)),
) -> Result(CoverageReport, CoverageError) {
  add_marked_module(project, source)
  each(extra_files, add_project_file(project, _))
  measure(settings(project), fn() { Nil })
}

/// The lines of one file of the report of a new project.
fn file_lines(
  settings: fn(MarkedProject) -> CoverageConfig,
  source: String,
  extra_files: List(#(String, String)),
  source_path: String,
) -> Result(List(LineCoverage), String) {
  let project = new_marked_project("ignore")
  case measure_marked(project, settings, source, extra_files) {
    Ok(coverage_report) ->
      Ok(lines_of(coverage_report, to_project(project, source_path)))
    Error(error) -> Error(string_of(error))
  }
}

/// The line numbers of src/marked.erl.
fn marked_line_numbers(source: String) -> Result(List(Int), String) {
  case file_lines(project_config, source, [], marked_path()) {
    Ok(lines) -> Ok(list.map(lines, line_number))
    Error(message) -> Error(message)
  }
}

fn lines_of(
  coverage_report: CoverageReport,
  source_path: String,
) -> List(LineCoverage) {
  case
    find(files(coverage_report), fn(file) {
      get_source_path(file) == source_path
    })
  {
    Ok(file) -> report.lines(file)
    Error(Nil) -> []
  }
}

fn line_number(line: LineCoverage) -> Int {
  line.line
}

/// Create a project with src/marked.erl and return the error that
/// measuring it gives.
fn measure_error(
  settings: fn(MarkedProject) -> CoverageConfig,
  source: String,
  extra_files: List(#(String, String)),
) -> Result(CoverageError, String) {
  let project = new_marked_project("ignore")
  case measure_marked(project, settings, source, extra_files) {
    Error(error) -> Ok(error_from_project(project, error))
    Ok(_) -> Error("expected coverage to fail")
  }
}

fn outside_erlang_path() -> String {
  "lib/outside.erl"
}

/// A merged LCOV record for `path` with a count of 1 on lines 1 to
/// `line_count`.
fn lcov_for_every_line(path: String, line_count: Int) -> String {
  "SF:"
  <> path
  <> "\n"
  <> concat(list.map(numbers_to(line_count), da_line))
  <> "end_of_record\n"
}

fn numbers_to(last: Int) -> List(Int) {
  case last {
    0 -> []
    _ -> list.append(numbers_to(last - 1), [last])
  }
}

fn da_line(line: Int) -> String {
  "DA:" <> to_string(line) <> ",1\n"
}

/// The lines of the file at `path` with `source_lines` that are left after
/// its ignore markers, when a merged LCOV file counts every line of it.
fn outside_lines_left(
  path: String,
  source_lines: List(String),
) -> Result(List(Int), String) {
  let extra_files = [
    #(path, join(source_lines, "\n")),
    #("merge.info", lcov_for_every_line(path, length(source_lines))),
  ]
  case
    file_lines(merge_config, marked_module(plain_body()), extra_files, path)
  {
    Ok(lines) -> Ok(list.map(lines, line_number))
    Error(message) -> Error(message)
  }
}

/// The error that measuring gives when a merged LCOV file covers the file at
/// `path` with `source_lines`.
fn outside_error(
  path: String,
  source_lines: List(String),
) -> Result(CoverageError, String) {
  measure_error(merge_config, marked_module(plain_body()), [
    #(path, join(source_lines, "\n")),
    #("merge.info", lcov_for_every_line(path, 1)),
  ])
}

@external(erlang, "dream_test_coverage_test_ffi", "format")
fn string_of(value: a) -> String

fn get_measured_fixture_lines() {
  case
    with_fixture_lock(fn() {
      measure(ignore_fixture_config(), fn() { ignored.describe(0) })
    })
  {
    Ok(coverage_report) ->
      Ok(list.map(
        lines_of(coverage_report, "test/coverage_ignore_fixtures/ignored.gleam"),
        line_number,
      ))
    Error(error) -> Error(string_of(error))
  }
}

fn get_function_line_numbers() {
  case
    with_fixture_lock(fn() { measure(ignore_fixture_config(), fn() { Nil }) })
  {
    Ok(coverage_report) ->
      Ok(list.map(
        lines_of(
          coverage_report,
          "test/coverage_ignore_fixtures/ignored_function.gleam",
        ),
        line_number,
      ))
    Error(error) -> Error(string_of(error))
  }
}

fn read_marked_lcov(project: MarkedProject, lcov_path: String) {
  case
    measure_marked(
      project,
      fn(project) { project_config(project) |> set_lcov_path(lcov_path) },
      marked_module(line_marker_body()),
      [],
    )
  {
    Ok(_) ->
      read(lcov_path)
      |> result.map(from_project(project, _))
      |> map_error(string_of)
    Error(error) -> Error(string_of(error))
  }
}

fn validate_marked_minimum(project: MarkedProject, config: CoverageConfig) {
  case
    measure_marked(
      project,
      fn(_) { config },
      marked_module(line_marker_body()),
      [
        #(
          "merge.info",
          "SF:src/marked.erl\nDA:5,1\nDA:7,0\nDA:8,1\nDA:9,1\nend_of_record\n",
        ),
      ],
    )
  {
    Ok(coverage_report) -> Ok(validate_minimum(config, coverage_report))
    Error(error) -> Error(string_of(error))
  }
}

fn get_invalid_marker_error(project: MarkedProject) {
  case start(project_config(project)) {
    Error(error) -> Ok(error_from_project(project, error))
    Ok(_) -> Error("expected start to fail")
  }
}
