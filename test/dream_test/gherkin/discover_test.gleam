import dream_test/file.{write}
import dream_test/gherkin/discover.{
  LoadResult, find_files, load, load_feature_suite, set_registry,
}
import dream_test/gherkin/parser.{
  FeatureLine, InvalidFeatureFile, InvalidFeatureFilePattern, ParseError,
  TagLine, UnexpectedLine, feature_file_error_to_string,
}
import dream_test/gherkin/steps.{type StepContext, given}
import dream_test/matchers.{
  contain, match_empty, match_equal, match_length, match_ok, require_match,
  should,
}
import dream_test/runner.{run, silent}
import dream_test/suite
import dream_test/types.{
  type AssertionFailure, type Status, type TestInfo, type TestResult, Failed,
  Passed, TestResult, get_tests,
}
import dream_test/unit.{describe, it}
import gleam/list.{map, wrap}
import gleam/option.{type Option, Some}

pub fn tests() {
  describe("dream_test/gherkin/discover", [
    it("find_files includes discover_a.feature", fn() {
      // Arrange
      let a = "test/tmp/features/discover_a.feature"
      let b = "test/tmp/features/discover_b.feature"
      let _ = write(a, "Feature: A\nScenario: One\n  Given ok\n")
      let _ = write(b, "Feature: B\nScenario: One\n  Given ok\n")

      let discovery = discover.features("test/tmp/features/discover_*.feature")

      // Act
      let files = find_files(discovery)

      // Assert
      files
      |> should
      |> match_ok()
      |> contain(a)
      |> require_match("expected discover_a.feature to be listed")
    }),

    it("find_files includes discover_b.feature", fn() {
      // Arrange
      let a = "test/tmp/features/discover_a.feature"
      let b = "test/tmp/features/discover_b.feature"
      let _ = write(a, "Feature: A\nScenario: One\n  Given ok\n")
      let _ = write(b, "Feature: B\nScenario: One\n  Given ok\n")

      let discovery = discover.features("test/tmp/features/discover_*.feature")

      // Act
      let files = find_files(discovery)

      // Assert
      files
      |> should
      |> match_ok()
      |> contain(b)
      |> require_match("expected discover_b.feature to be listed")
    }),

    it("load returns errors for invalid feature files (non-happy path)", fn() {
      // Arrange
      let bad = "./test/tmp/features/discover_bad.feature"
      let _ = write(bad, "NOT GHERKIN\n")
      let discovery =
        discover.features("./test/tmp/features/discover_bad.feature")

      // Act
      let LoadResult(features: _features, errors: errors) = load(discovery)

      // Assert
      errors
      |> should
      |> match_length(1)
      |> require_match("expected one parse error for invalid feature")
    }),

    it(
      "load returns no features for invalid feature files (non-happy path)",
      fn() {
        // Arrange
        let bad = "./test/tmp/features/discover_bad_2.feature"
        let _ = write(bad, "NOT GHERKIN\n")
        let discovery =
          discover.features("./test/tmp/features/discover_bad_2.feature")

        // Act
        let LoadResult(features: features, errors: _errors) = load(discovery)

        // Assert
        features
        |> should
        |> match_empty()
        |> require_match("expected no parsed features for invalid input")
      },
    ),

    it(
      "load_feature_suite converts parse errors into failing tests tagged parse-error",
      fn() {
        // Arrange
        let bad = "./test/tmp/features/discover_bad_suite.feature"
        let _ = write(bad, "NOT GHERKIN\n")

        let suite =
          discover.features("./test/tmp/features/discover_bad_suite.feature")
          |> set_registry(steps.new(initial: Nil))
          |> load_feature_suite("Features")

        // Act
        let run_results =
          runner.new([suite])
          |> run()
          |> get_tests

        // Assert: at least one result is tagged parse-error
        let tags = case run_results {
          [TestResult(tags: tags, ..)] -> tags
          _ -> []
        }
        tags
        |> should
        |> contain("parse-error")
        |> require_match("expected a parse-error test result")
      },
    ),

    it("load gives a parse error as the path and the parser message", fn() {
      // Arrange
      let _ = write("./test/tmp/features/discover_text.feature", "NOT\n")

      // Act
      let LoadResult(features: _, errors: errors) =
        discover.features("./test/tmp/features/discover_text.feature")
        |> load()

      // Assert
      errors
      |> should
      |> match_equal([
        InvalidFeatureFile(
          path: "test/tmp/features/discover_text.feature",
          error: ParseError(
            line: 1,
            problem: UnexpectedLine("NOT", [
              TagLine,
              FeatureLine,
            ]),
          ),
        ),
      ])
      |> require_match("the error should name the path and the message")
    }),

    it(
      "load_feature_suite names a parse error test after the path and message",
      fn() {
        // Arrange
        let _ = write("./test/tmp/features/discover_name.feature", "NOT\n")

        let discovered =
          discover.features("./test/tmp/features/discover_name.feature")
          |> set_registry(steps.new(initial: Nil))
          |> load_feature_suite("Features")

        // Act
        let actual_value = test_names(suite.tests(discovered))

        // Assert
        actual_value
        |> should
        |> match_equal([
          "Parse Error: test/tmp/features/discover_name.feature: line 1: Found \"NOT\", but expected a tag line or a Feature line.",
        ])
        |> require_match("the test name should hold the path and the message")
      },
    ),

    it(
      "load_feature_suite gives the full path with ': ' as the parse error source",
      fn() {
        // Arrange
        let _ = write("./test/tmp/features/discover: colon.feature", "NOT\n")

        let discovered =
          discover.features("./test/tmp/features/discover: colon.feature")
          |> set_registry(steps.new(initial: Nil))
          |> load_feature_suite("Features")

        // Act
        let actual_value = test_sources(suite.tests(discovered))

        // Assert
        actual_value
        |> should
        |> match_equal([Some("test/tmp/features/discover: colon.feature")])
        |> require_match("the source should be the whole path")
      },
    ),

    it("load gives an error for a pattern that matches no files", fn() {
      // Arrange
      let result =
        discover.features("./test/tmp/features/no_such_*.feature")
        |> load()

      // Act
      let actual_value = #(
        result.features,
        map(result.errors, feature_file_error_to_string),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(
        #([], [
          "No feature files match the pattern \"./test/tmp/features/no_such_*.feature\"",
        ]),
      )
      |> require_match("a pattern without files should be an error")
    }),

    it(
      "load_feature_suite fails a run for a pattern that matches no files",
      fn() {
        // Arrange
        let results =
          discover.features("./test/tmp/features/no_such_*.feature")
          |> set_registry(steps.new(initial: Nil))
          |> load_feature_suite("Features")
          |> wrap
          |> runner.new
          |> run()
          |> get_tests

        // Act
        let actual_value = #(
          map(results, result_name),
          map(results, result_status),
          map(results, result_tags),
          map(results, result_messages),
        )

        // Assert
        actual_value
        |> should
        |> match_equal(
          #(
            [
              "No feature files match the pattern \"./test/tmp/features/no_such_*.feature\"",
            ],
            [Failed],
            [["no-feature-files"]],
            [
              [
                "No feature files found for the pattern (see test name for the cause)",
              ],
            ],
          ),
        )
        |> require_match("a pattern without files should fail the run")
      },
    ),

    it("find_files gives an empty list for a pattern without files", fn() {
      // Act
      let actual_value =
        discover.features("./test/tmp/features/no_such_*.feature")
        |> find_files()

      // Assert
      actual_value
      |> should
      |> match_equal(Ok([]))
      |> require_match("a pattern without files should list no files")
    }),

    it("find_files gives an error for a pattern that cannot be searched", fn() {
      // Act
      let observed_value =
        discover.features("./test/tmp/features/{a.feature")
        |> find_files()
      // Assert
      observed_value
      |> should
      |> match_equal(
        Error(InvalidFeatureFilePattern(
          pattern: "./test/tmp/features/{a.feature",
          reason: "error:{badpattern,missing_delimiter}",
        )),
      )
      |> require_match("a malformed pattern should be an error")
    }),

    it("load gives an error for a pattern that cannot be searched", fn() {
      // Arrange
      let result =
        discover.features("./test/tmp/features/{a.feature")
        |> load()

      // Act
      let actual_value = #(
        result.features,
        map(result.errors, feature_file_error_to_string),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(
        #([], [
          "Cannot search for feature files with the pattern \"./test/tmp/features/{a.feature\": error:{badpattern,missing_delimiter}",
        ]),
      )
      |> require_match("a malformed pattern should be an error")
    }),

    it(
      "load_feature_suite fails a run for a pattern that cannot be searched",
      fn() {
        // Arrange
        let results =
          discover.features("./test/tmp/features/{a.feature")
          |> set_registry(steps.new(initial: Nil))
          |> load_feature_suite("Features")
          |> wrap
          |> runner.new
          |> silent
          |> run()
          |> get_tests

        // Act
        let actual_value = #(
          map(results, result_name),
          map(results, result_status),
          map(results, result_tags),
          map(results, result_messages),
        )

        // Assert
        actual_value
        |> should
        |> match_equal(
          #(
            [
              "Cannot search for feature files with the pattern \"./test/tmp/features/{a.feature\": error:{badpattern,missing_delimiter}",
            ],
            [Failed],
            [["invalid-feature-pattern"]],
            [
              [
                "The feature file pattern cannot be searched (see test name for the cause)",
              ],
            ],
          ),
        )
        |> require_match("a malformed pattern should fail the run")
      },
    ),

    it("load_feature_suite runs the scenarios with the attached registry", fn() {
      // Arrange
      let _ =
        write(
          "./test/tmp/features/discover_good.feature",
          "Feature: Good\n  Scenario: One\n    Given a thing\n",
        )
      let registry = steps.new(initial: Nil) |> given("a thing", step_ok)

      let suite =
        discover.features("./test/tmp/features/discover_good.feature")
        |> set_registry(registry)
        |> load_feature_suite("Features")

      // Act
      let actual_value =
        runner.new([suite])
        |> run()
        |> get_tests
        |> map(result_status)

      // Assert
      actual_value
      |> should
      |> match_equal([Passed])
      |> require_match("the scenario should pass with the registry handler")
    }),
  ])
}

fn test_names(tests: List(TestInfo)) -> List(String) {
  map(tests, test_name)
}

fn test_name(info: TestInfo) -> String {
  info.name
}

fn test_sources(tests: List(TestInfo)) -> List(Option(String)) {
  map(tests, test_source)
}

fn test_source(info: TestInfo) -> Option(String) {
  info.source
}

fn result_status(result: TestResult) -> Status {
  result.status
}

fn step_ok(_state: Nil, _context: StepContext) -> Result(Nil, String) {
  Ok(Nil)
}

fn result_tags(result: TestResult) -> List(String) {
  result.tags
}

fn result_messages(result: TestResult) -> List(String) {
  map(result.failures, failure_message)
}

fn failure_message(failure: AssertionFailure) -> String {
  failure.message
}

fn result_name(result: TestResult) -> String {
  result.name
}
