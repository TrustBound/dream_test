//// Black-box tests of `coverage.exclude`.

import coverage_fixtures/sample.{classify}
import dream_test/coverage.{
  type CoverageConfig, type CoverageError, EverySourceFileExcluded,
  ExcludeMatchedNothing, add_lcov_source, exclude, new, omit_lcov, set_lcov_path,
  set_minimum_percent, set_source_directory, start, validate_minimum,
}
import dream_test/coverage_project_support.{
  add_damaged_beam, add_source, compile_source, measure, project, project_config,
  unique_name, with_fixture_lock,
}
import dream_test/coverage_reports/report.{
  type CoverageReport, files, get_source_path,
}
import dream_test/file.{read, write}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, group, it}
import gleam/list.{length, map}

pub fn tests() {
  describe("coverage.exclude", [
    group("excluding", [
      it("leaves files that match a ** pattern out of the report", fn() {
        // Act
        let actual_value =
          fixture_config()
          |> exclude(nested_pattern())
          |> measured_paths()

        // Assert
        actual_value
        |> should
        |> match_equal(
          Ok([
            "test/coverage_fixtures/coverage_fixture_ffi.erl",
            "test/coverage_fixtures/sample.gleam",
          ]),
        )
        |> require_match("expected nested/deep.gleam to be excluded")
      }),
      it("matches file names inside any folder", fn() {
        // Act
        let actual_value =
          fixture_config()
          |> exclude(ffi_pattern())
          |> measured_paths()

        // Assert
        actual_value
        |> should
        |> match_equal(
          Ok([
            "test/coverage_fixtures/nested/deep.gleam",
            "test/coverage_fixtures/sample.gleam",
          ]),
        )
        |> require_match("expected the FFI file to be excluded")
      }),
      it("accepts a pattern that starts with ./", fn() {
        // Act
        let actual_value =
          fixture_config()
          |> exclude("./test/coverage_fixtures/sample.gleam")
          |> measured_paths()

        // Assert
        actual_value
        |> should
        |> match_equal(
          Ok([
            "test/coverage_fixtures/coverage_fixture_ffi.erl",
            "test/coverage_fixtures/nested/deep.gleam",
          ]),
        )
        |> require_match("expected sample.gleam to be excluded")
      }),
      it("excludes the files of every pattern", fn() {
        // Act
        let actual_value =
          fixture_config()
          |> exclude(nested_pattern())
          |> exclude(ffi_pattern())
          |> measured_paths()

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(["test/coverage_fixtures/sample.gleam"]))
        |> require_match("expected only sample.gleam to be left")
      }),
      it("accepts a pattern whose files an earlier pattern excluded", fn() {
        // Act
        let actual_value =
          fixture_config()
          |> exclude("test/coverage_fixtures/**/*.gleam")
          |> exclude("test/coverage_fixtures/sample.gleam")
          |> measured_paths()

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(["test/coverage_fixtures/coverage_fixture_ffi.erl"]))
        |> require_match("expected only the FFI file to be left")
      }),
      it("does not add line counters to an excluded module", fn() {
        // Arrange
        let source_directory = project("excluded")
        add_source(
          source_directory,
          "exclude_kept.erl",
          "-module(exclude_kept).\n",
        )
        compile_source(source_directory, "exclude_kept.erl", "debug_info")
        add_source(
          source_directory,
          "exclude_damaged.erl",
          "-module(exclude_damaged).\n",
        )
        add_damaged_beam(source_directory, "exclude_damaged")

        // Act
        let actual_value = get_project_paths(source_directory)

        // Assert
        actual_value
        |> should
        |> match_equal(
          Ok(["test/../build/coverage/projects/excluded/src/exclude_kept.erl"]),
        )
        |> require_match("expected the damaged module to be skipped")
      }),
      it("leaves excluded files out of the LCOV file", fn() {
        // Arrange
        let path = test_directory() <> "/lcov.info"
        let _ =
          with_fixture_lock(fn() {
            measure(
              fixture_config()
                |> set_lcov_path(path)
                |> exclude(nested_pattern())
                |> exclude(ffi_pattern()),
              fn() { classify(1) },
            )
          })

        // Act
        let actual_value = read(path)

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(
          "TN:\nSF:test/coverage_fixtures/sample.gleam\nDA:7,1\nDA:8,1\nDA:9,0\nDA:14,0\nLF:4\nLH:2\nend_of_record\n",
        ))
        |> require_match("expected only the sample.gleam record")
      }),
      it("leaves excluded files out of the minimum", fn() {
        // Arrange
        let config =
          fixture_config()
          |> set_minimum_percent(50.0)
          |> exclude(nested_pattern())
          |> exclude(ffi_pattern())

        // Act
        let actual_value =
          with_fixture_lock(fn() { validate_measured_minimum(config) })

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(Nil))
        |> require_match("expected 2 of 4 lines to reach 50%")
      }),
      it("drops merged line counts for excluded files", fn() {
        // Arrange
        let directory = test_directory()
        let _ =
          write(
            directory <> "/part.info",
            "SF:test/coverage_fixtures/nested/deep.gleam\nDA:4,3\nend_of_record\n",
          )

        // Act
        let actual_value =
          fixture_config()
          |> add_lcov_source(directory <> "/*.info")
          |> exclude(nested_pattern())
          |> measured_paths()

        // Assert
        actual_value
        |> should
        |> match_equal(
          Ok([
            "test/coverage_fixtures/coverage_fixture_ffi.erl",
            "test/coverage_fixtures/sample.gleam",
          ]),
        )
        |> require_match("expected the merged deep.gleam record to be dropped")
      }),
      it(
        "drops merged line counts for an excluded file spelled another way",
        fn() {
          // Arrange
          let directory = test_directory()
          let _ =
            write(
              directory <> "/part.info",
              "SF:./test/coverage_fixtures//nested/deep.gleam\nDA:4,3\nend_of_record\n",
            )

          // Act
          let actual_value =
            fixture_config()
            |> add_lcov_source(directory <> "/*.info")
            |> exclude(nested_pattern())
            |> measured_paths()

          // Assert
          actual_value
          |> should
          |> match_equal(
            Ok([
              "test/coverage_fixtures/coverage_fixture_ffi.erl",
              "test/coverage_fixtures/sample.gleam",
            ]),
          )
          |> require_match(
            "expected the merged deep.gleam record to be dropped",
          )
        },
      ),
    ]),

    group("errors", [
      it("returns ExcludeMatchedNothing when no file matches", fn() {
        // Act
        let actual_value =
          fixture_config()
          |> exclude("test/coverage_fixtures/generated/**")
          |> start_error()

        // Assert
        actual_value
        |> should
        |> match_equal(
          Ok(ExcludeMatchedNothing(
            "test/coverage_fixtures/generated/**",
            "test/coverage_fixtures",
          )),
        )
        |> require_match("expected ExcludeMatchedNothing")
      }),
      it(
        "returns ExcludeMatchedNothing for a file outside the source directory",
        fn() {
          // Act
          let actual_value =
            fixture_config()
            |> exclude("src/dream_test/coverage.gleam")
            |> start_error()

          // Assert
          actual_value
          |> should
          |> match_equal(
            Ok(ExcludeMatchedNothing(
              "src/dream_test/coverage.gleam",
              "test/coverage_fixtures",
            )),
          )
          |> require_match("expected ExcludeMatchedNothing")
        },
      ),
      it("returns ExcludeMatchedNothing for a folder without **", fn() {
        // Act
        let actual_value =
          fixture_config()
          |> exclude("test/coverage_fixtures/nested")
          |> start_error()

        // Assert
        actual_value
        |> should
        |> match_equal(
          Ok(ExcludeMatchedNothing(
            "test/coverage_fixtures/nested",
            "test/coverage_fixtures",
          )),
        )
        |> require_match("expected ExcludeMatchedNothing")
      }),
      it("checks the patterns before any module gets line counters", fn() {
        // Act
        let actual_value =
          with_fixture_lock(fn() {
            let _ =
              fixture_config()
              |> exclude("test/coverage_fixtures/generated/**")
              |> start()
            count_fixture_files()
          })

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(3))
        |> require_match("expected a second start to succeed")
      }),
      it("returns EverySourceFileExcluded when no file is left", fn() {
        // Act
        let actual_value =
          fixture_config()
          |> exclude("test/coverage_fixtures/**")
          |> start_error()

        // Assert
        actual_value
        |> should
        |> match_equal(Ok(EverySourceFileExcluded("test/coverage_fixtures")))
        |> require_match("expected EverySourceFileExcluded")
      }),
    ]),
  ])
}

fn fixture_config() -> CoverageConfig {
  new()
  |> set_source_directory("test/coverage_fixtures")
  |> omit_lcov()
}

fn nested_pattern() -> String {
  "test/coverage_fixtures/nested/**"
}

fn ffi_pattern() -> String {
  "test/**/*_ffi.erl"
}

/// A new, empty directory for one test's files.
fn test_directory() -> String {
  "build/coverage/exclude_tests/" <> unique_name()
}

/// Measure `classify(1)` with `config`, and list the paths of the report's
/// files.
fn measured_paths(config: CoverageConfig) -> Result(List(String), String) {
  case with_fixture_lock(fn() { measure(config, fn() { classify(1) }) }) {
    Ok(coverage_report) -> Ok(source_paths(coverage_report))
    Error(error) -> Error(string_of(error))
  }
}

fn source_paths(coverage_report: CoverageReport) -> List(String) {
  map(files(coverage_report), get_source_path)
}

/// Start coverage with `config`, and return the start error.
fn start_error(config: CoverageConfig) -> Result(CoverageError, String) {
  case with_fixture_lock(fn() { start(config) }) {
    Error(error) -> Ok(error)
    Ok(_) -> Error("expected start to fail")
  }
}

@external(erlang, "dream_test_coverage_test_ffi", "format")
fn string_of(value: a) -> String

fn get_project_paths(source_directory: String) {
  case
    measure(
      project_config(source_directory)
        |> exclude(
          "test/../build/coverage/projects/excluded/src/exclude_damaged.erl",
        ),
      fn() { Nil },
    )
  {
    Ok(coverage_report) -> Ok(source_paths(coverage_report))
    Error(error) -> Error(string_of(error))
  }
}

fn validate_measured_minimum(config: CoverageConfig) {
  case measure(config, fn() { classify(1) }) {
    Ok(coverage_report) ->
      validate_minimum(config: config, report: coverage_report)
    Error(error) -> Error(error)
  }
}

fn count_fixture_files() {
  case measure(fixture_config(), fn() { classify(1) }) {
    Ok(coverage_report) -> Ok(length(files(coverage_report)))
    Error(error) -> Error(string_of(error))
  }
}
