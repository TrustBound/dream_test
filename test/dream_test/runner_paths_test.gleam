//// Black-box tests of runner paths: exit_on_failure without
//// failures, silent, filters with hooks, suite hooks and suite info.

import coverage_fixtures/sample.{classify}
import dream_test/child_timeout.{with_child_timeout}
import dream_test/coverage.{
  type CoverageConfig, add_lcov_source, omit_lcov, set_minimum_percent,
  set_minimum_percent_per_file, set_source_directory,
}
import dream_test/coverage_project_support.{with_fixture_lock}
import dream_test/coverage_runner_mains.{after_run_marker}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/progress
import dream_test/runner.{
  Output, add_after_all_suites, add_before_all_suites, add_before_each_suite,
  load_coverage_settings, output, set_exit_on_failure, set_progress_reporter,
  set_test_filter, silent,
}
import dream_test/suite
import dream_test/types.{
  type Status, type TestResult, AssertionOk, Passed, Test, Tree, Unit, WithInput,
  get_full_name, get_tests,
}
import dream_test/unit.{
  after_all, after_each, before_all, before_each, describe, group, it,
}
import gleam/erlang/process.{type Subject, new_subject, receive, send}
import gleam/list.{index_map, map, reverse}
import gleam/option.{type Option, None, Some}
import gleam/string.{contains, inspect, split_once}

pub fn tests() {
  describe("dream_test/runner paths", [
    it(
      "set_exit_on_failure stops with status 1 for a teardown failure only",
      fn() {
        // Act
        let actual_value =
          run_main_in_new_vm(
            "dream_test@coverage_runner_mains",
            "teardown_failure_with_exit_on_failure",
          ).0

        // Assert
        actual_value
        |> should
        |> match_equal(1)
        |> require_match("a teardown failure should give exit status 1")
      },
    )
      |> with_child_timeout,

    it(
      "a failed run ends the program before the next line (Gleam 1.13 and older)",
      fn() {
        // Act
        let actual_value =
          run_main_in_new_vm(
            "dream_test@coverage_runner_mains",
            "failed_run_then_marker",
          )
          |> status_and_marker

        // Assert
        actual_value
        |> should
        |> match_equal(#(1, False))
        |> require_match("expected status 1 and no line after runner.run")
      },
    )
      |> with_child_timeout,

    it(
      "a failed run ends the program before the next line (Gleam 1.14 and newer)",
      fn() {
        // Act
        let actual_value =
          run_main_like_new_gleam_in_new_vm(
            "dream_test@coverage_runner_mains",
            "failed_run_then_marker",
          )
          |> status_and_marker

        // Assert
        actual_value
        |> should
        |> match_equal(#(1, False))
        |> require_match("expected status 1 and no line after runner.run")
      },
    )
      |> with_child_timeout,

    it("a second run does not start after a failed run", fn() {
      // Act
      let actual_value =
        run_main_in_new_vm(
          "dream_test@coverage_runner_mains",
          "failed_run_then_second_run",
        )
        |> status_and_marker

      // Assert
      actual_value
      |> should
      |> match_equal(#(1, False))
      |> require_match("expected status 1 and no before_all of a second run")
    })
      |> with_child_timeout,

    it("set_exit_on_failure returns the results when every test passes", fn() {
      // Act
      let actual_value =
        runner.new([
          describe("root", [
            it("passes", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        ])
        |> set_exit_on_failure()
        |> silent()
        |> runner.run()
        |> get_tests
        |> statuses

      // Assert
      actual_value
      |> should
      |> match_equal([Passed])
      |> require_match("a passing run should return without halting")
    }),

    it("set_test_filter drops a suite that has no selected test", fn() {
      // Act
      let actual_value =
        runner.new([
          describe("kept", [
            it("keep", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
          describe("dropped", [
            it("drop", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        ])
        |> set_test_filter(fn(info) { info.name == "keep" })
        |> silent()
        |> runner.run()
        |> get_tests
        |> full_names

      // Assert
      actual_value
      |> should
      |> match_equal([["kept", "keep"]])
      |> require_match("only the kept suite should run")
    }),

    it("set_test_filter keeps a selected test in a nested group", fn() {
      // Act
      let actual_value =
        runner.new([
          describe("root", [
            group("inner", [
              it("keep", fn() {
                // Act
                let outcome = AssertionOk

                // Assert
                Ok(outcome)
              }),
              it("drop", fn() {
                // Act
                let outcome = AssertionOk

                // Assert
                Ok(outcome)
              }),
            ]),
          ]),
        ])
        |> set_test_filter(fn(info) { info.name == "keep" })
        |> silent()
        |> runner.run()
        |> get_tests
        |> full_names

      // Assert
      actual_value
      |> should
      |> match_equal([["root", "inner", "keep"]])
      |> require_match("only the kept test of the nested group should run")
    }),

    it("set_test_filter keeps the hooks of a selected group", fn() {
      // Arrange
      let suite =
        describe("root", [
          before_all(fn() { Ok(Nil) }),
          before_each(fn() { Ok(Nil) }),
          after_each(fn() { Ok(Nil) }),
          after_all(fn() { Ok(Nil) }),
          group("empty", [
            it("drop", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
          it("keep", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])

      // Act
      let actual_value =
        runner.new([suite])
        |> set_test_filter(fn(info) { info.name == "keep" })
        |> silent()
        |> runner.run()
        |> get_tests
        |> full_names

      // Assert
      actual_value
      |> should
      |> match_equal([["root", "keep"]])
      |> require_match("the kept test should run with the group's hooks")
    }),

    it("runs every add_before_all_suites hook in order", fn() {
      // Arrange
      let calls = new_subject()
      let _ =
        runner.new([
          describe("root", [
            it("passes", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        ])
        |> add_before_all_suites(fn(_suites) { record(calls, "first") })
        |> add_before_all_suites(fn(_suites) { record(calls, "second") })
        |> silent()
        |> runner.run()
        |> get_tests

      // Act
      let actual_value = received(calls)

      // Assert
      actual_value
      |> should
      |> match_equal(["first", "second"])
      |> require_match("both before_all_suites hooks should run in order")
    }),

    it("runs every add_after_all_suites hook in order", fn() {
      // Arrange
      let calls = new_subject()
      let _ =
        runner.new([
          describe("root", [
            it("passes", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        ])
        |> add_after_all_suites(fn(_suites) { record(calls, "first") })
        |> add_after_all_suites(fn(_suites) { record(calls, "second") })
        |> silent()
        |> runner.run()
        |> get_tests

      // Act
      let actual_value = received(calls)

      // Assert
      actual_value
      |> should
      |> match_equal(["first", "second"])
      |> require_match("both after_all_suites hooks should run in order")
    }),

    it("runs no add_before_each_suite for a suite without tests", fn() {
      // The hook records nothing, so the helper gives the empty list.

      // Act
      let actual_value = suite_source([])

      // Assert
      actual_value
      |> should
      |> match_equal("[]")
      |> require_match("a suite without tests runs no suite hook")
    }),

    it("gives the suite source when every test has the same source", fn() {
      // Act
      let actual_value = suite_source([Some("a"), Some("a")])

      // Assert
      actual_value
      |> should
      |> match_equal("Some(\"a\")")
      |> require_match("one shared source should be the suite source")
    }),

    it("gives no suite source when the first test has no source", fn() {
      // Act
      let actual_value = suite_source([None, Some("a")])

      // Assert
      actual_value
      |> should
      |> match_equal("None")
      |> require_match("a first test without a source gives no source")
    }),

    it("gives no suite source when two tests have different sources", fn() {
      // Act
      let actual_value = suite_source([Some("a"), Some("b")])

      // Assert
      actual_value
      |> should
      |> match_equal("None")
      |> require_match("different sources give no suite source")
    }),

    it("gives no suite source when a later test has no source", fn() {
      // Act
      let actual_value = suite_source([Some("a"), None])

      // Assert
      actual_value
      |> should
      |> match_equal("None")
      |> require_match("a later test without a source gives no source")
    }),

    it(
      "reports an add_before_each_suite failure to the progress reporter",
      fn() {
        // Arrange
        let lines = new_subject()
        let _ =
          runner.new([
            describe("root", [
              it("passes", fn() {
                // Act
                let outcome = AssertionOk

                // Assert
                Ok(outcome)
              }),
            ]),
          ])
          |> add_before_each_suite(fn(_info) { Error("no suite") })
          |> set_progress_reporter(progress.new())
          |> output(
            Output(out: fn(text) { send(lines, text) }, error: fn(text) {
              send(lines, text)
            }),
          )
          |> runner.run()
          |> get_tests

        // Act
        let actual_value =
          received(lines)
          |> map(after_bar)

        // Assert
        actual_value
        |> should
        |> match_equal(["0% ", "100% root › passes ", "100% done \n"])
        |> require_match(
          "the progress line of the failed test should be written",
        )
      },
    ),

    it("silent discards the progress output", fn() {
      // Act
      let actual_value =
        runner.new([
          describe("root", [
            it("passes", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        ])
        |> set_progress_reporter(progress.new())
        |> silent()
        |> runner.run()
        |> get_tests
        |> statuses

      // Assert
      actual_value
      |> should
      |> match_equal([Passed])
      |> require_match("a silent run should still return its results")
    }),

    it("coverage writes no error output when coverage succeeds", fn() {
      // Act
      let actual_value = fixture_coverage_run(fixture_coverage())

      // Assert
      actual_value
      |> should
      |> match_equal(#([Passed], []))
      |> require_match("a good coverage run should write no error")
    }),

    it("coverage reports a total below the minimum", fn() {
      // Act
      let actual_value =
        fixture_coverage_run(fixture_coverage() |> set_minimum_percent(100.0))

      // Assert
      actual_value
      |> should
      |> match_equal(
        #([Passed], [
          "\nCoverage failed\n  Coverage 33.3% is below the minimum 100.0% (needs 4 more lines).\n  Reason: 2 of 6 executable lines ran, and the minimum needs 6.\n  Fix: add tests for the lines that did not run (coverage.show_missing() lists them), or lower coverage.minimum_percent(...).\n\nTests: 1 passed. The exit status is not changed, because exit_on_failure is off.\n",
        ]),
      )
      |> require_match("the total minimum failure should be written")
    }),

    it("coverage reports a file below the per-file minimum", fn() {
      // Act
      let actual_value =
        fixture_coverage_run(
          fixture_coverage() |> set_minimum_percent_per_file(100.0),
        )

      // Assert
      actual_value
      |> should
      |> match_equal(
        #([Passed], [
          "\nCoverage failed\n  Coverage of 3 files is below the per-file minimum 100.0%:\n    test/coverage_fixtures/coverage_fixture_ffi.erl 0.0%, 0 of 1 lines ran (needs 1 more line)\n    test/coverage_fixtures/nested/deep.gleam 0.0%, 0 of 1 lines ran (needs 1 more line)\n    test/coverage_fixtures/sample.gleam 50.0%, 2 of 4 lines ran (needs 2 more lines)\n  Reason: coverage.minimum_percent_per_file(...) needs each measured file to reach the minimum, and too few executable lines ran in these files.\n  Fix: add tests for the lines that did not run in these files (coverage.show_missing() lists them), or lower coverage.minimum_percent_per_file(...).\n\nTests: 1 passed. The exit status is not changed, because exit_on_failure is off.\n",
        ]),
      )
      |> require_match("the per-file minimum failure should be written")
    }),

    it("coverage reports a source directory it cannot start with", fn() {
      // Act
      let actual_value =
        fixture_coverage_run(
          coverage.new()
          |> set_source_directory("test/no_such_coverage_directory")
          |> omit_lcov(),
        )

      // Assert
      actual_value
      |> should
      |> match_equal(
        #([Passed], [
          "\nCoverage failed\n  Could not find the source directory \"test/no_such_coverage_directory\".\n  Reason: coverage measures the .gleam and .erl files in this directory, and no directory with this name exists where the tests run.\n  Fix: run `gleam test` from the project folder, or set the path with coverage.source_directory(...).\n\nTests: 1 passed. The exit status is not changed, because exit_on_failure is off.\n",
        ]),
      )
      |> require_match("the start failure should be written")
    }),

    it("coverage reports an error when it finishes", fn() {
      // Act
      let actual_value =
        fixture_coverage_run(
          fixture_coverage()
          |> add_lcov_source("build/coverage/runner_paths_none/*.info"),
        )

      // Assert
      actual_value
      |> should
      |> match_equal(
        #([Passed], [
          "\nCoverage failed\n  No LCOV files match \"build/coverage/runner_paths_none/*.info\".\n  Reason: coverage.merge_lcov(...) adds coverage written by other runs, and nothing has written a file that matches this pattern.\n  Fix: check that the other runs write their LCOV files to a path that matches before this run finishes, or remove coverage.merge_lcov(...).\n\nTests: 1 passed. The exit status is not changed, because exit_on_failure is off.\n",
        ]),
      )
      |> require_match("the finish failure should be written")
    }),

    it("load_coverage_settings runs without coverage when unset", fn() {
      // Arrange
      let errors = new_subject()

      // Act
      let actual_value =
        runner.new([
          describe("root", [
            it("passes", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        ])
        |> load_coverage_settings(fixture_coverage())
        |> output(
          Output(out: fn(_text) { Nil }, error: fn(text) { send(errors, text) }),
        )
        |> runner.run()
        |> get_tests
        |> statuses
        |> fn(result) { #(result, received(errors)) }

      // Assert
      actual_value
      |> should
      |> match_equal(#([Passed], []))
      |> require_match("an unset variable should run without coverage")
    }),
  ])
}

@external(erlang, "dream_test_coverage_test_ffi", "run_main_in_new_vm")
fn run_main_in_new_vm(module: String, function: String) -> #(Int, String)

@external(erlang, "dream_test_coverage_test_ffi", "run_main_like_new_gleam_in_new_vm")
fn run_main_like_new_gleam_in_new_vm(
  module: String,
  function: String,
) -> #(Int, String)

/// The exit status, and whether the output has the marker that the mains
/// write after a failed run.
fn status_and_marker(run: #(Int, String)) -> #(Int, Bool) {
  #(run.0, contains(run.1, after_run_marker))
}

/// Coverage of the fixture modules, without an LCOV file.
fn fixture_coverage() -> CoverageConfig {
  coverage.new()
  |> set_source_directory("test/coverage_fixtures")
  |> omit_lcov()
}

/// Run one test that calls `sample.classify(1)` with `config`, and return
/// the statuses and the error output.
fn fixture_coverage_run(
  config: CoverageConfig,
) -> #(List(Status), List(String)) {
  with_fixture_lock(fn() {
    let errors = new_subject()
    let results =
      runner.new([
        describe("root", [
          it("classifies", fn() {
            // Act
            let _ = classify(1)

            // Assert
            Ok(AssertionOk)
          }),
        ]),
      ])
      |> runner.coverage(config)
      |> output(
        Output(out: fn(_text) { Nil }, error: fn(text) { send(errors, text) }),
      )
      |> runner.run()
      |> get_tests
    #(statuses(results), received(errors))
  })
}

/// The source the runner gives a suite whose tests have `sources`.
fn suite_source(sources: List(Option(String))) -> String {
  let tests =
    index_map(sources, fn(source, index) {
      Test(
        name: "t" <> inspect(index),
        tags: [],
        kind: Unit,
        run: WithInput(fn(_nil) { Ok(AssertionOk) }),
        timeout_ms: None,
        source: source,
      )
    })
  let seen = new_subject()
  let _ =
    runner.new([
      suite.build_from_tree(Tree(
        initial: Nil,
        name: "s",
        tags: [],
        tests: tests,
      )),
    ])
    |> add_before_each_suite(fn(info) { record(seen, inspect(info.source)) })
    |> silent()
    |> runner.run()
    |> get_tests
  case received(seen) {
    [source] -> source
    other -> inspect(other)
  }
}

/// The text after the progress bar of a progress line.
fn after_bar(line: String) -> String {
  case split_once(line, "] ") {
    Ok(#(_bar, text)) -> text
    Error(Nil) -> line
  }
}

fn record(subject: Subject(String), text: String) -> Result(Nil, String) {
  send(subject, text)
  Ok(Nil)
}

/// Every message in `subject`'s queue, oldest first.
fn received(subject: Subject(String)) -> List(String) {
  received_loop(subject, [])
}

fn received_loop(
  subject: Subject(String),
  collected: List(String),
) -> List(String) {
  case receive(subject, 0) {
    Ok(text) -> received_loop(subject, [text, ..collected])
    Error(Nil) -> reverse(collected)
  }
}

fn statuses(results: List(TestResult)) -> List(Status) {
  map(results, fn(result) { result.status })
}

fn full_names(results: List(TestResult)) -> List(List(String)) {
  map(results, fn(result) { get_full_name(result.groups, result.name) })
}
