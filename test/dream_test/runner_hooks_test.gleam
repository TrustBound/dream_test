import dream_test/context
import dream_test/discover.{find_modules, load_suites}
import dream_test/file.{error_to_string, read, write}
import dream_test/gherkin/discover.{features, load_feature_suite, set_registry} as _
import dream_test/gherkin/steps.{type StepContext, given, new}
import dream_test/matchers.{build_failure, match_equal, require_match, should}
import dream_test/runner.{
  add_after_all_suites, add_after_each_suite, add_after_each_test,
  add_before_all_suites, add_before_each_suite, add_before_each_test, run,
  set_max_concurrency,
}
import dream_test/types.{
  type Status, type SuiteInfo, type TestInfo, type TestResult,
  AfterAllSuitesHook, AfterEachSuiteHook, AfterEachTestHook, AssertionOk, Passed,
  SetupFailed, TeardownFailed, Unit, get_full_name, get_hook_failures, get_tests,
}
import dream_test/unit.{describe, group, it, with_tags}
import dream_test/unit_context.{
  after_all, after_each, before_all, before_each, describe as ctx_describe,
  it as ctx_it,
}
import gleam/list.{map}
import gleam/option.{type Option, None, Some}

pub fn tests() {
  describe("runner hooks", [
    it("runner per-test hooks wrap suite hooks", fn() {
      // Arrange
      let log_path = "test/fixtures/file/temp/runner_hooks_order.txt"

      let suite =
        ctx_describe("root", context.value(Nil), [
          before_all(fn(_context: Nil) { write_string(log_path, "") }),
          before_each(fn(_context: Nil) {
            append_line(log_path, "suite_before\n")
          }),
          after_each(fn(_context: Nil) {
            append_line(log_path, "suite_after\n")
          }),
          ctx_it("passes", fn(_context: Nil) {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])

      let results =
        runner.new([suite])
        |> set_max_concurrency(1)
        |> add_before_each_test(fn(_info) {
          append_line(log_path, "runner_before\n")
        })
        |> add_after_each_test(fn(_info) {
          append_line(log_path, "runner_after\n")
        })
        |> run()
        |> get_tests

      let assert [_r] = results

      // Act
      let actual_value = read(log_path)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(
        "runner_before\nsuite_before\nsuite_after\nrunner_after\n",
      ))
      |> require_match("runner hooks should wrap suite hooks")
    }),

    it("runner add_before_each_test sees the full name, tags, and kind", fn() {
      // Arrange
      let suite =
        describe("root", [
          group("group", [
            it("leaf", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            })
            |> with_tags(["leaf"]),
          ])
          |> with_tags(["group"]),
        ])

      // Act
      let results =
        runner.new([suite])
        |> add_before_each_test(fn(info) { validate_leaf_metadata(info) })
        |> run()
        |> get_tests

      let assert [r1] = results

      // Assert
      r1.status
      |> should
      |> match_equal(Passed)
      |> require_match("expected metadata to be correct")
    }),

    it("runner per-suite hooks wrap suite before_all/after_all", fn() {
      // Arrange
      let log_path = "test/fixtures/file/temp/runner_hooks_suite_order.txt"
      let _ = write_string(log_path, "")

      let suite =
        ctx_describe("suite_one", context.value(Nil), [
          before_all(fn(_context: Nil) {
            append_line(log_path, "suite_before_all\n")
          }),
          after_all(fn(_context: Nil) {
            append_line(log_path, "suite_after_all\n")
          }),
          ctx_it("passes", fn(_context: Nil) {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])

      let results =
        runner.new([suite])
        |> set_max_concurrency(1)
        |> add_before_each_suite(fn(_suite) {
          append_line(log_path, "runner_before_suite\n")
        })
        |> add_after_each_suite(fn(_suite) {
          append_line(log_path, "runner_after_suite\n")
        })
        |> run()
        |> get_tests

      let assert [_r] = results

      // Act
      let actual_value = read(log_path)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(
        "runner_before_suite\nsuite_before_all\nsuite_after_all\nrunner_after_suite\n",
      ))
      |> require_match("runner suite hooks should wrap suite hooks")
    }),

    it("an add_before_all_suites failure gives SetupFailed to every test", fn() {
      // Act
      let actual_value =
        runner.new([
          describe("suite_one", [
            it("a", fn() {
              // Act
              let reason = "should not run"

              // Assert
              panic as reason
            }),
          ]),
          describe("suite_two", [
            it("b", fn() {
              // Act
              let reason = "should not run"

              // Assert
              panic as reason
            }),
          ]),
        ])
        |> add_before_all_suites(fn(_suites) { Error("nope") })
        |> run()
        |> get_tests
        |> status_and_operators

      // Assert
      actual_value
      |> should
      |> match_equal([
        #("a", SetupFailed, ["before_all_suites"]),
        #("b", SetupFailed, ["before_all_suites"]),
      ])
      |> require_match("every test should be SetupFailed")
    }),

    it("add_after_all_suites runs after an add_before_all_suites failure", fn() {
      // Act
      let actual_value =
        runner.new([
          describe("suite", [
            it("a", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        ])
        |> add_before_all_suites(fn(_suites) { Error("nope") })
        |> add_after_all_suites(fn(_suites) { Error("cleanup") })
        |> run()
        |> get_hook_failures

      // Assert
      actual_value
      |> should
      |> match_equal([
        TeardownFailed(hook: AfterAllSuitesHook, path: [], message: "cleanup"),
      ])
      |> require_match("after_all_suites should run and its failure be kept")
    }),

    it("an add_after_all_suites failure adds no test result", fn() {
      // Act
      let actual_value =
        runner.new([
          describe("suite", [
            it("a", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        ])
        |> add_after_all_suites(fn(_suites) { Error("cleanup") })
        |> run()
        |> get_tests
        |> status_and_operators

      // Assert
      actual_value
      |> should
      |> match_equal([#("a", Passed, [])])
      |> require_match("a failing after_all_suites should add no test result")
    }),

    it("an add_after_all_suites failure does not stop the next one", fn() {
      // Act
      let actual_value =
        runner.new([
          describe("suite", [
            it("a", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        ])
        |> add_after_all_suites(fn(_suites) { Error("first") })
        |> add_after_all_suites(fn(_suites) { Error("second") })
        |> run()
        |> get_hook_failures

      // Assert
      actual_value
      |> should
      |> match_equal([
        TeardownFailed(hook: AfterAllSuitesHook, path: [], message: "first"),
        TeardownFailed(hook: AfterAllSuitesHook, path: [], message: "second"),
      ])
      |> require_match("every after_all_suites hook should run")
    }),

    it(
      "an add_before_each_suite failure gives SetupFailed to its suite only",
      fn() {
        // Act
        let actual_value =
          runner.new([
            describe("suite_one", [
              it("boom", fn() {
                // Act
                let reason = "should not run"

                // Assert
                panic as reason
              }),
            ]),
            describe("suite_two", [
              it("ok", fn() {
                // Act
                let outcome = AssertionOk

                // Assert
                Ok(outcome)
              }),
            ]),
          ])
          |> add_before_each_suite(fail_for_suite_one)
          |> run()
          |> get_tests
          |> status_and_operators

        // Assert
        actual_value
        |> should
        |> match_equal([
          #("boom", SetupFailed, ["before_each_suite"]),
          #("ok", Passed, []),
        ])
        |> require_match("only the tests of suite_one should be SetupFailed")
      },
    ),

    it("add_after_each_suite runs after an add_before_each_suite failure", fn() {
      // Act
      let actual_value =
        runner.new([
          describe("suite_one", [
            it("boom", fn() {
              // Act
              let reason = "should not run"

              // Assert
              panic as reason
            }),
          ]),
        ])
        |> add_before_each_suite(fail_for_suite_one)
        |> add_after_each_suite(fail_for_suite_one)
        |> run()
        |> get_hook_failures

      // Assert
      actual_value
      |> should
      |> match_equal([
        TeardownFailed(
          hook: AfterEachSuiteHook,
          path: ["suite_one"],
          message: "suite_one failed",
        ),
      ])
      |> require_match("after_each_suite should run and its failure be kept")
    }),

    it("an add_after_each_suite failure does not stop the next one", fn() {
      // Act
      let actual_value =
        runner.new([
          describe("suite", [
            it("a", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        ])
        |> add_after_each_suite(fn(_suite) { Error("first") })
        |> add_after_each_suite(fn(_suite) { Error("second") })
        |> run()
        |> get_hook_failures

      // Assert
      actual_value
      |> should
      |> match_equal([
        TeardownFailed(
          hook: AfterEachSuiteHook,
          path: ["suite"],
          message: "first",
        ),
        TeardownFailed(
          hook: AfterEachSuiteHook,
          path: ["suite"],
          message: "second",
        ),
      ])
      |> require_match("every after_each_suite hook should run")
    }),

    it(
      "add_before_each_test failure yields SetupFailed under parallel execution",
      fn() {
        // Arrange
        let suite =
          describe("parallel_suite", [
            it("ok", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
            it("fail", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ])

        let results =
          runner.new([suite])
          |> set_max_concurrency(2)
          |> add_before_each_test(fn(info) { validate_test_name(info) })
          |> run()
          |> get_tests

        // Act
        let actual_value = find_result_by_name(results, "fail")

        // Assert
        assert_setup_failed(actual_value)
      },
    ),

    it("an add_after_each_test failure keeps the status of the test", fn() {
      // Act
      let actual_value =
        runner.new([
          describe("suite", [
            it("after", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        ])
        |> add_after_each_test(fn(_info) { Error("boom") })
        |> run()
        |> get_tests
        |> status_and_operators

      // Assert
      actual_value
      |> should
      |> match_equal([#("after", Passed, [])])
      |> require_match("a failing after_each_test should not change the status")
    }),

    it("add_after_each_test runs after a failing add_after_each_test", fn() {
      // Act
      let actual_value =
        runner.new([
          describe("suite", [
            it("after", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        ])
        |> add_after_each_test(fn(_info) { Error("first") })
        |> add_after_each_test(fn(_info) { Error("second") })
        |> run()
        |> get_hook_failures

      // Assert
      actual_value
      |> should
      |> match_equal([
        TeardownFailed(
          hook: AfterEachTestHook,
          path: ["suite", "after"],
          message: "first",
        ),
        TeardownFailed(
          hook: AfterEachTestHook,
          path: ["suite", "after"],
          message: "second",
        ),
      ])
      |> require_match("every after_each_test hook should run")
    }),

    it("unit discovery populates source with module name", fn() {
      // Arrange
      let discovery = discover.tests("dream_test/runner_test.gleam")

      // Act
      let actual_value = find_modules(discovery)

      // Assert
      case actual_value {
        Ok([module_name]) -> {
          let log_path =
            "test/fixtures/file/temp/runner_hooks_source_module.txt"
          let _ = write_string(log_path, "")
          let suites = load_suites(discovery)

          let _ =
            runner.new(suites)
            |> add_before_each_suite(fn(suite) {
              write_suite_source(suite, log_path)
            })
            |> run()
            |> get_tests

          read(log_path)
          |> should
          |> match_equal(Ok(module_name))
          |> require_match("suite source should match module name")
        }
        _ -> Ok(build_failure("expected one discovered module"))
      }
    }),

    it("gherkin discovery populates source with .feature path", fn() {
      // Arrange
      let feature_path = "test/fixtures/file/temp/runner_hooks_source.feature"
      let content =
        "Feature: Source\n" <> "\n" <> "Scenario: One\n" <> "  Given ok\n"

      let _ = write(feature_path, content)

      let registry =
        new(initial: Nil)
        |> given("ok", step_ok)

      let suite =
        features(feature_path)
        |> set_registry(registry)
        |> load_feature_suite("gherkin_source")

      let log_path = "test/fixtures/file/temp/runner_hooks_source_gherkin.txt"
      let _ = write_string(log_path, "")

      let _ =
        runner.new([suite])
        |> add_before_each_test(fn(info) { write_test_source(info, log_path) })
        |> run()
        |> get_tests

      // Act
      let actual_value = read(log_path)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(feature_path))
      |> require_match("gherkin test source should be .feature path")
    }),
  ])
}

fn append_line(path: String, line: String) -> Result(Nil, String) {
  case read(path) {
    Ok(existing) -> write_string(path, existing <> line)
    Error(e) -> Error(error_to_string(e))
  }
}

fn write_string(path: String, content: String) -> Result(Nil, String) {
  case write(path, content) {
    Ok(_) -> Ok(Nil)
    Error(e) -> Error(error_to_string(e))
  }
}

fn find_result_by_name(
  results: List(TestResult),
  name: String,
) -> Option(TestResult) {
  case results {
    [] -> None
    [r, ..rest] -> find_named_result(r, name, rest)
  }
}

fn step_ok(_state: Nil, _context: StepContext) -> Result(Nil, String) {
  Ok(Nil)
}

fn fail_for_suite_one(suite: SuiteInfo) -> Result(Nil, String) {
  case suite.name == "suite_one" {
    True -> Error("suite_one failed")
    False -> Ok(Nil)
  }
}

fn status_and_operators(
  results: List(TestResult),
) -> List(#(String, Status, List(String))) {
  map(results, fn(result) {
    #(
      result.name,
      result.status,
      map(result.failures, fn(failure) { failure.operator }),
    )
  })
}

fn validate_test_name(info: TestInfo) {
  case info.name == "fail" {
    True -> Error("nope")
    False -> Ok(Nil)
  }
}

fn assert_setup_failed(actual_value: Option(TestResult)) {
  case actual_value {
    Some(result) ->
      result.status
      |> should
      |> match_equal(SetupFailed)
      |> require_match("failed test should be SetupFailed")
    None -> Ok(build_failure("expected test named 'fail'"))
  }
}

fn write_suite_source(suite: SuiteInfo, log_path: String) {
  case suite.source {
    Some(value) -> write_string(log_path, value)
    None -> write_string(log_path, "<none>")
  }
}

fn write_test_source(info: TestInfo, log_path: String) {
  case info.source {
    Some(value) -> write_string(log_path, value)
    None -> Error("missing source")
  }
}

fn find_named_result(r: TestResult, name: String, rest: List(TestResult)) {
  case r.name == name {
    True -> Some(r)
    False -> find_result_by_name(rest, name)
  }
}

fn validate_leaf_metadata(info: TestInfo) {
  case info.name, get_full_name(info.groups, info.name), info.tags, info.kind {
    "leaf", ["root", "group", "leaf"], ["group", "leaf"], Unit -> Ok(Nil)
    _, _, _, _ -> Error("metadata mismatch")
  }
}
