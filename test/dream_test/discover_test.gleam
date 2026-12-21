import dream_test/discover.{
  LoadResult, add_path, find_modules, format_discovery_error, load, load_suite,
  load_suites,
}
import dream_test/matchers.{
  contain, match_equal, match_length, require_match, should,
}
import dream_test/runner.{run, silent}
import dream_test/suite.{type TestSuite}
import dream_test/types.{
  type AssertionFailure, type Status, type TestInfo, type TestResult,
  AssertionFailure, Failed, Passed, get_full_name, get_tests,
}
import dream_test/unit.{describe, it}
import gleam/list.{flat_map, length, map, wrap}
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/string.{contains, starts_with}

pub fn tests() {
  describe("dream_test/discover", [
    it("can discover a specific test module", fn() {
      // Act
      let result =
        discover.new()
        |> add_path("dream_test/unit_test.gleam")
        |> find_modules()

      // Assert
      result
      |> should
      |> match_equal(Ok(["dream_test@unit_test"]))
      |> require_match("expected discovery to find the unit_test module")
    }),

    it("dedupes modules when the same path is added twice", fn() {
      // Arrange
      let result =
        discover.new()
        |> add_path("dream_test/unit_test.gleam")
        |> add_path("dream_test/unit_test.gleam")
        |> find_modules()

      let assert Ok(mods) = result

      // Act
      let actual_value = mods

      // Assert
      actual_value
      |> should
      |> match_length(1)
      |> contain("dream_test@unit_test")
      |> require_match("expected no duplicates")
    }),

    it("gives an error when only a module with no test source matches", fn() {
      // Act
      let actual_value =
        discover.new()
        |> add_path("dream_test/file.gleam")
        |> find_modules()

      // Assert
      actual_value
      |> result.map_error(format_discovery_error)
      |> should
      |> match_equal(Error(
        "dream_test/file.gleam: no test module matches the pattern",
      ))
      |> require_match("a src module should not be discovered")
    }),

    it("gives an error when only a module with no tests function matches", fn() {
      // Act
      let actual_value =
        discover.new()
        |> add_path("fixtures/test_results.gleam")
        |> find_modules()

      // Assert
      actual_value
      |> result.map_error(format_discovery_error)
      |> should
      |> match_equal(Error(
        "fixtures/test_results.gleam: no test module matches the pattern",
      ))
      |> require_match("a module without tests() should not be discovered")
    }),

    it("load_suites fails a run whose pattern matches no module", fn() {
      // Act
      let actual_value =
        discover.new()
        |> add_path("no_such_folder/**_test.gleam")
        |> load_suites()
        |> runner.new()
        |> silent()
        |> run()
        |> get_tests
        |> map(name_status_and_messages)

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(
          "Discovery Error: no_such_folder/**_test.gleam: no test module matches the pattern",
          Failed,
          ["Failed to discover/load test modules (see test name for details)"],
        ),
      ])
      |> require_match("a pattern with no module should fail the run")
    }),

    it("reports a pattern it cannot search", fn() {
      // Act
      let observed_value =
        discover.new()
        |> add_path("{")
        |> find_modules()
      // Assert
      observed_value
      |> result.map_error(format_discovery_error)
      |> should
      |> match_equal(Error(
        "{: cannot search for test modules: error:{badpattern,missing_delimiter}",
      ))
      |> require_match("a bad pattern should give an error")
    }),

    it("load gives a module whose suite has a context", fn() {
      // Act
      let actual_value = load_errors("context_suite")

      // Assert
      actual_value
      |> should
      |> match_equal([])
      |> require_match("load should accept a suite with a context")
    }),

    it("load_suites runs a context suite with its own context", fn() {
      // Act
      let actual_value =
        runner.new(
          discover.new()
          |> add_path("discovery_fixtures/context_suite.gleam")
          |> load_suites(),
        )
        |> silent()
        |> run()
        |> get_tests
        |> map(name_status_and_messages)

      // Assert
      actual_value
      |> should
      |> match_equal([#("gets the context", Passed, [])])
      |> require_match("the context suite should get the context 41")
    }),

    it("keeps the .feature path as the source of a Gherkin suite", fn() {
      // Act
      let actual_value =
        discover.new()
        |> add_path("discovery_fixtures/feature_suite.gleam")
        |> load_suites()
        |> flat_map(suite_test_sources)

      // Assert
      actual_value
      |> should
      |> match_equal([Some("test/discovery_fixtures/feature_suite.feature")])
      |> require_match("the source should stay the path of the .feature file")
    }),

    it("load_suite runs each suite with its own context", fn() {
      // Act
      let actual_value =
        runner.new([
          discover.new()
          |> add_path("discovery_fixtures/context_suite.gleam")
          |> add_path("discovery_fixtures/hooked_suite.gleam")
          |> load_suite("all"),
        ])
        |> silent()
        |> run()
        |> get_tests
        |> map(full_name_and_status)

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(["all", "context_suite", "gets the context"], Passed),
        #(["all", "hooked_suite", "passes"], Passed),
        #(["all", "hooked_suite", "nested", "passes too"], Passed),
      ])
      |> require_match("each suite should keep its context under the group")
    }),

    it("accepts a module path without an extension", fn() {
      // Act
      let actual_value =
        discover.new()
        |> add_path("discovery_fixtures/hooked_suite")
        |> find_modules()

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(["discovery_fixtures@hooked_suite"]))
      |> require_match("a path without .gleam should be discovered")
    }),

    it("accepts a beam file name", fn() {
      // Act
      let actual_value =
        discover.tests("discovery_fixtures/hooked_suite.beam")
        |> find_modules()

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(["discovery_fixtures@hooked_suite"]))
      |> require_match("a path with .beam should be discovered")
    }),

    it("load reports a module whose tests function crashes", fn() {
      // Arrange
      let LoadResult(suites: suites, errors: errors) =
        discover.new()
        |> add_path("discovery_fixtures/crashing_suite.gleam")
        |> load()
      // Act
      let observed_value = #(
        length(suites),
        map(errors, starts_with(
          _,
          "discovery_fixtures@crashing_suite: tests() crashed: error:#{",
        )),
        map(errors, contains(_, "crashing_suite fixture")),
      )
      // Assert
      observed_value
      |> should
      |> match_equal(#(0, [True], [True]))
      |> require_match("load should give the crash with its reason")
    }),

    it("load reports a module whose tests function gives no suite", fn() {
      // Act
      let actual_value =
        ["not_a_suite", "bad_root_tags_suite"]
        |> flat_map(load_errors)

      // Assert
      actual_value
      |> should
      |> match_equal([
        "discovery_fixtures@not_a_suite: tests() did not return a test suite: 42",
        "discovery_fixtures@bad_root_tags_suite: tests() did not return a test suite: {tree,nil,<<\"bad_root_tags_suite\">>,[1],[]}",
      ])
      |> require_match("load should name the module and the value")
    }),

    it("load reports a suite value with a part that is not a part", fn() {
      // Act
      let observed_value =
        [
          #(
            "bad_part_suite",
            "discovery_fixtures@bad_part_suite: tests() did not return a test suite: {test_suite,<<\"bad_part_suite\">>,[nil]}",
          ),
          #(
            "bad_test_info_suite",
            "discovery_fixtures@bad_test_info_suite: tests() did not return a test suite: {test_suite,<<\"bad_test_info_suite\">>,[{part,{place,[],none},[nil],",
          ),
        ]
        |> map(has_one_load_error_starting_with)
      // Assert
      observed_value
      |> should
      |> match_equal([True, True])
      |> require_match("load should name the module and the value")
    }),

    it("load_suites adds a failing test for each load error", fn() {
      // Act
      let actual_value =
        discover.new()
        |> add_path("discovery_fixtures/not_a_suite.gleam")
        |> load_suites()
        |> runner.new()
        |> run()
        |> get_tests
        |> map(summary)

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(
          [
            "Discovery Errors",
            "Discovery Error: discovery_fixtures@not_a_suite: tests() did not return a test suite: 42",
          ],
          Failed,
          [
            AssertionFailure(
              operator: "discover",
              message: "Failed to discover/load test modules (see test name for details)",
              payload: None,
            ),
          ],
        ),
      ])
      |> require_match("to_suites should add a failing discovery error test")
    }),

    it("load_suite puts suites and load errors under one group", fn() {
      // Act
      let actual_value =
        discover.new()
        |> add_path("discovery_fixtures/hooked_suite.gleam")
        |> add_path("discovery_fixtures/not_a_suite.gleam")
        |> load_suite("all")
        |> wrap()
        |> runner.new()
        |> run()
        |> get_tests
        |> map(fn(result) {
          #(get_full_name(result.groups, result.name), result.status)
        })

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(
          [
            "all",
            "Discovery Error: discovery_fixtures@not_a_suite: tests() did not return a test suite: 42",
          ],
          Failed,
        ),
        #(["all", "hooked_suite", "passes"], Passed),
        #(["all", "hooked_suite", "nested", "passes too"], Passed),
      ])
      |> require_match("to_suite should hold the error test and the suite")
    }),

    it("gives the module as the source of tests in nested groups", fn() {
      // Act
      let actual_value =
        discover.new()
        |> add_path("discovery_fixtures/hooked_suite.gleam")
        |> load_suites()
        |> flat_map(suite_test_sources)

      // Assert
      actual_value
      |> should
      |> match_equal([
        Some("discovery_fixtures@hooked_suite"),
        Some("discovery_fixtures@hooked_suite"),
      ])
      |> require_match("every test should have the module as its source")
    }),

    it("reports a module whose beam file cannot be loaded", fn() {
      // Arrange
      let directory = "build/discovery_broken_beams"
      add_broken_beam_first_in_path(
        directory,
        "discovery_fixtures@unloadable_suite",
      )
      let result =
        discover.new()
        |> add_path("discovery_fixtures/unloadable_suite.gleam")
        |> find_modules()

      // Act
      remove_from_path(directory)

      // Assert
      result
      |> result.map_error(format_discovery_error)
      |> should
      |> match_equal(Error(
        "discovery_fixtures@unloadable_suite: cannot load the module: badfile",
      ))
      |> require_match("a module that cannot load should be an error")
    }),

    it("reports a module that cannot load once for two patterns", fn() {
      // Arrange
      let directory = "build/discovery_broken_beams_twice"
      add_broken_beam_first_in_path(
        directory,
        "discovery_fixtures@unloadable_suite",
      )
      let result =
        discover.new()
        |> add_path("discovery_fixtures/unloadable_suite.gleam")
        |> add_path("discovery_fixtures/unloadable_*.gleam")
        |> find_modules()

      // Act
      remove_from_path(directory)

      // Assert
      result
      |> result.map_error(format_discovery_error)
      |> should
      |> match_equal(Error(
        "discovery_fixtures@unloadable_suite: cannot load the module: badfile",
      ))
      |> require_match("a module that cannot load should be one error")
    }),
  ])
}

/// The load errors of the discovery fixture `name`.
fn load_errors(name: String) -> List(String) {
  let LoadResult(suites: _, errors: errors) =
    discover.new()
    |> add_path("discovery_fixtures/" <> name <> ".gleam")
    |> load()
  errors
}

fn suite_test_sources(suite: TestSuite) -> List(Option(String)) {
  map(suite.tests(suite), test_source)
}

fn test_source(info: TestInfo) -> Option(String) {
  info.source
}

/// Whether the fixture has one load error, and it starts with the text.
fn has_one_load_error_starting_with(fixture: #(String, String)) -> Bool {
  case load_errors(fixture.0) {
    [error] -> starts_with(error, fixture.1)
    _ -> False
  }
}

/// The name, the status and the failure messages of a result.
fn name_status_and_messages(
  result: TestResult,
) -> #(String, Status, List(String)) {
  #(result.name, result.status, map(result.failures, failure_message))
}

fn failure_message(failure: AssertionFailure) -> String {
  failure.message
}

fn full_name_and_status(result: TestResult) -> #(List(String), Status) {
  #(get_full_name(result.groups, result.name), result.status)
}

/// Put `directory` first in the code path, with a broken `<module>.beam`.
@external(erlang, "dream_test_coverage_test_ffi", "add_broken_beam_first_in_path")
fn add_broken_beam_first_in_path(directory: String, module: String) -> Nil

@external(erlang, "dream_test_coverage_test_ffi", "remove_from_path")
fn remove_from_path(directory: String) -> Nil

fn summary(
  result: TestResult,
) -> #(List(String), Status, List(AssertionFailure)) {
  #(get_full_name(result.groups, result.name), result.status, result.failures)
}
