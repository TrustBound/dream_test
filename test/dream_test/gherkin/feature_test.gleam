import dream_test/file.{write}
import dream_test/gherkin/feature.{
  InlineStep, and, asterisk, background, build_with_background, but, scenario,
  set_tags,
} as gfeature
import dream_test/gherkin/parser.{
  feature_file_error_to_string, parse_error_to_string, parse_file, parse_string,
}
import dream_test/gherkin/steps.{
  type StepContext, type StepRegistry, build_feature_suite, format_step_error,
  get_int,
}
import dream_test/gherkin/types.{And, Asterisk, But, Given, Then, When} as _
import dream_test/matchers.{build_failure, match_equal, require_match, should}
import dream_test/reporters/gherkin.{format_scenarios}
import dream_test/runner.{run, set_max_concurrency, set_test_filter, silent}
import dream_test/suite.{type TestSuite}
import dream_test/types.{
  type AssertionFailure, type AssertionResult, type FailurePayload, type Status,
  type TestInfo, type TestResult, AssertionFailure, AssertionOk,
  AssertionPending, EqualityFailure, GherkinScenario, Passed, Pending,
  StepFailure, TestResult, get_tests,
} as _
import dream_test/unit.{describe, it}
import gleam/int.{parse}
import gleam/list.{append, flat_map, flatten, map, take, unique}
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/string.{concat, drop_start, inspect, join, split, starts_with}

pub fn tests() {
  describe("dream_test/gherkin/feature", [
    it("inline feature() builds a runnable suite", fn() {
      // Arrange
      let registry =
        steps.new(initial: Nil)
        |> steps.given("a thing", gherkin_step_ok)
        |> steps.then("it works", gherkin_check_ok)

      let suite =
        gfeature.feature("Inline Feature", registry, [
          scenario("Scenario 1", [
            gfeature.given("a thing"),
            gfeature.then("it works"),
          ]),
        ])

      // Act
      let results =
        runner.new([suite])
        |> run()
        |> get_tests

      // Assert
      assert_scenario(results)
    }),

    it("set_tags adds scenario tags to the resulting test result", fn() {
      // Arrange
      let registry =
        steps.new(initial: Nil)
        |> steps.given("a thing", gherkin_step_ok)

      let suite =
        gfeature.feature("Inline Tags", registry, [
          scenario("Scenario 1", [gfeature.given("a thing")])
          |> set_tags(["smoke"]),
        ])

      // Act
      let results =
        runner.new([suite])
        |> run()
        |> get_tests

      // Assert
      assert_scenario_tags(results)
    }),

    it("build_feature_suite runs one test for each Examples row", fn() {
      // Arrange
      let content =
        "Feature: F\n"
        <> "Scenario Outline: O\n"
        <> "  Given the value is <n>\n"
        <> "Examples:\n"
        <> "  | n |\n"
        <> "  | 1 |\n"
        <> "  | 2 |\n"
      let registry =
        steps.new(initial: Nil)
        |> steps.given("the value is {int}", gherkin_step_ok)

      // Act
      let actual_value =
        run_parsed(content, registry)
        |> map(name_path_and_status)

      // Assert
      actual_value
      |> should
      |> match_equal([
        #("F::O (Example 1)", Passed),
        #("F::O (Example 2)", Passed),
      ])
      |> require_match("each examples row should run with its value")
    }),

    it("build_feature_suite puts each Rule in a group named Rule: <name>", fn() {
      // Act
      let actual_value =
        run_parsed(rules_feature(), rules_registry())
        |> map(group_and_name)

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(["F"], "Outside"),
        #(["F", "Rule: Stock"], "Sell"),
        #(["F", "Rule:"], "Nameless"),
      ])
      |> require_match("expected one group for each Rule")
    }),

    it(
      "build_feature_suite gives a Rule scenario the Feature and Rule tags",
      fn() {
        // Act
        let actual_value =
          run_parsed(rules_feature(), rules_registry())
          |> map(result_tags)

        // Assert
        actual_value
        |> should
        |> match_equal([["f", "outside"], ["f", "r", "sell"], ["f"]])
        |> require_match(
          "expected Feature tags, then Rule tags, then scenario tags",
        )
      },
    ),

    it("a tag filter sees the Rule tags on each test of the Rule", fn() {
      // Act
      let actual_value =
        run_parsed_filtered(rules_feature(), rules_registry(), has_rule_tag)
        |> map(result_name)

      // Assert
      actual_value
      |> should
      |> match_equal(["Sell"])
      |> require_match("only the scenario in the Rule should run")
    }),

    it("a tag filter sees the Feature tags on each test", fn() {
      // Act
      let actual_value =
        run_parsed_filtered(rules_feature(), rules_registry(), has_feature_tag)
        |> map(result_name)

      // Assert
      actual_value
      |> should
      |> match_equal(["Outside", "Sell", "Nameless"])
      |> require_match("every scenario should run")
    }),

    it(
      "build_feature_suite runs the Feature Background, then the Rule Background",
      fn() {
        // Act
        let actual_value =
          run_parsed(rules_feature(), rules_registry())
          |> map(result_status)

        // Assert
        actual_value
        |> should
        |> match_equal([Passed, Passed, Passed])
        |> require_match("expected the Background steps to run in order")
      },
    ),

    it("build_feature_suite gives the Rule scenario id the Rule group", fn() {
      // Act
      let actual_value =
        run_parsed(rules_feature(), rules_registry())
        |> map(scenario_name_path)

      // Assert
      actual_value
      |> should
      |> match_equal([
        "F::Outside",
        "F::Rule: Stock::Sell",
        "F::Rule:::Nameless",
      ])
      |> require_match("expected the Rule group in each id")
    }),

    it(
      "build_feature_suite gives a scenario in a Rule the Rule in its kind",
      fn() {
        // Act
        let actual_value =
          run_parsed(rules_feature(), rules_registry())
          |> map(scenario_rule)

        // Assert
        actual_value
        |> should
        |> match_equal([None, Some("Rule: Stock"), Some("Rule:")])
        |> require_match(
          "expected the Rule group in the kind of each Rule scenario",
        )
      },
    ),

    it("the Gherkin report prints a Rule and a scenario outside it", fn() {
      // Act
      let actual_value =
        run_parsed(rules_feature(), rules_registry())
        |> map(without_duration)
        |> format_scenarios

      // Assert
      actual_value
      |> should
      |> match_equal(
        "Feature: F
  Scenario: Outside ✓
  Rule: Stock
    Scenario: Sell ✓
  Rule:
    Scenario: Nameless ✓
",
      )
      |> require_match("expected the Rule headings from the result kinds")
    }),

    it(
      "the Gherkin report prints a Feature named like a Rule as a Feature",
      fn() {
        // Arrange
        let registry =
          steps.new(initial: Nil)
          |> steps.then("done", gherkin_check_ok)
        let suite =
          gfeature.feature("Rule: refunds", registry, [
            scenario("Paying back", [gfeature.then("done")]),
          ])

        // Act
        let actual_value =
          run_suites([suite])
          |> map(without_duration)
          |> format_scenarios

        // Assert
        actual_value
        |> should
        |> match_equal("Feature: Rule: refunds\n  Scenario: Paying back ✓\n")
        |> require_match(
          "a Feature named like a Rule should print as a Feature",
        )
      },
    ),

    it(
      "build_feature_suite names example rows after their Examples section",
      fn() {
        // Act
        let actual_value =
          run_parsed(examples_feature(), examples_registry())
          |> map(result_name)

        // Assert
        actual_value
        |> should
        |> match_equal([
          "O (Small, Example 1)",
          "O (Small, Example 2)",
          "O (Example 3)",
        ])
        |> require_match("expected the Examples name and a running count")
      },
    ),

    it("build_feature_suite gives example rows the Examples tags", fn() {
      // Act
      let actual_value =
        run_parsed(examples_feature(), examples_registry())
        |> map(result_tags)

      // Assert
      actual_value
      |> should
      |> match_equal([["o", "small"], ["o", "small"], ["o", "big"]])
      |> require_match("expected the scenario tags, then the Examples tags")
    }),

    it("build_feature_suite runs no test for Examples without a table", fn() {
      // Act
      let actual_value =
        run_parsed(
          "Feature: F\n  Scenario Outline: O\n    Given the value is <n>\n    Examples:\n",
          examples_registry(),
        )

      // Assert
      actual_value
      |> should
      |> match_equal([])
      |> require_match("expected no test")
    }),

    it(
      "build_feature_suite runs a scenario outline without Examples one time",
      fn() {
        // Act
        let actual_value =
          run_parsed(
            "Feature: F\n  Scenario Outline: O\n    Given the value is 1\n",
            examples_registry(),
          )
          |> map(result_name)

        // Assert
        actual_value
        |> should
        |> match_equal(["O"])
        |> require_match("expected one test")
      },
    ),

    it(
      "build_feature_suite gives the DataTable and DocString to the handlers",
      fn() {
        // Arrange
        let content =
          "Feature: F\n"
          <> "Scenario: S\n"
          <> "  Given a table\n"
          <> "    | a | b |\n"
          <> "  Then a doc string\n"
          <> "\"\"\"\n"
          <> "hello\n"
          <> "\"\"\"\n"
        let registry =
          steps.new(initial: Nil)
          |> steps.given("a table", expect_table)
          |> steps.then("a doc string", expect_doc_string)

        // Act
        let actual_value =
          run_parsed(content, registry)
          |> map(fn(result) { result.failures })

        // Assert
        actual_value
        |> should
        |> match_equal([[]])
        |> require_match("handlers should get the step arguments")
      },
    ),

    it(
      "build_feature_suite gives a step both its DataTable and its DocString",
      fn() {
        // Arrange
        let registry =
          steps.new(initial: Nil)
          |> steps.given("a step with both arguments", expect_both_arguments)

        // Act
        let actual_value =
          run_file(
            conformance_directory <> "step_with_datatable_and_docstring.feature",
            registry,
          )
          |> map(result_failures)

        // Assert
        actual_value
        |> should
        |> match_equal([[], []])
        |> require_match("expected the handler to get both arguments")
      },
    ),

    it("build_feature_suite puts the example values in the scenario name", fn() {
      // Act
      let actual_value =
        run_file(
          conformance_directory <> "example_tokens_everywhere.feature",
          steps.new(initial: Nil),
        )
        |> map(result_name)

      // Assert
      actual_value
      |> should
      |> match_equal(["the un (Example 1)", "the uno (Example 2)"])
      |> require_match("expected the example values in the names")
    }),

    it("build_feature_suite puts the example values in the DocString", fn() {
      // Arrange
      let registry =
        steps.new(initial: Nil)
        |> steps.given("the {}", fail_with_doc_string)

      // Act
      let actual_value =
        run_file(
          conformance_directory <> "example_tokens_everywhere.feature",
          registry,
        )
        |> map(result_failure_messages)

      // Assert
      actual_value
      |> should
      |> match_equal([["trois"], ["tres"]])
      |> require_match("expected the example values in the DocString")
    }),

    it(
      "build_feature_suite puts the example values in a DocString with a media type",
      fn() {
        // Arrange
        let registry =
          steps.new(initial: Nil)
          |> steps.given("this file:", fail_with_doc_string)

        // Act
        let actual_value =
          run_file(
            conformance_directory <> "scenario_outline_with_docstring.feature",
            registry,
          )
          |> map(result_failure_messages)

        // Assert
        actual_value
        |> should
        |> match_equal([["Greeting:Hello"], ["Greeting:Bonjour"]])
        |> require_match("expected the example values in the DocString")
      },
    ),

    it(
      "build_feature_suite puts the example values in the DataTable cells",
      fn() {
        // Arrange
        let registry =
          steps.new(initial: Nil)
          |> steps.given("the {}", fail_with_table)

        // Act
        let actual_value =
          run_file(
            conformance_directory <> "example_tokens_everywhere.feature",
            registry,
          )
          |> map(result_failure_messages)

        // Assert
        actual_value
        |> should
        |> match_equal([["cinq"], ["cinco"]])
        |> require_match("expected the example values in the DataTable")
      },
    ),

    it(
      "build_feature_suite uses the first column of a repeated example header",
      fn() {
        // Act
        let actual_value =
          run_parsed(
            "Feature: F\n  Scenario Outline: O\n    Given <x>\n    Examples:\n      | x | x |\n      | 1 | 2 |\n",
            steps.new(initial: Nil),
          )
          |> map(result_failure_messages)

        // Assert
        actual_value
        |> should
        |> match_equal([["Undefined step: Given 1"]])
        |> require_match("expected the headers to replace in column order")
      },
    ),

    it(
      "build_feature_suite runs no Background steps for a scenario with no steps",
      fn() {
        // Act
        let actual_value =
          run_parsed(
            "Feature: F\n  Background:\n    Given missing\n  Scenario: S\n",
            steps.new(initial: Nil),
          )
          |> map(result_status)

        // Assert
        actual_value
        |> should
        |> match_equal([Passed])
        |> require_match("expected the Background to be left out")
      },
    ),

    it(
      "build_feature_suite runs no Background steps for an example row with no steps",
      fn() {
        // Act
        let actual_value =
          run_parsed(
            "Feature: F\n  Background:\n    Given missing\n  Scenario Outline: O\n    Examples:\n      | n |\n      | 1 |\n",
            steps.new(initial: Nil),
          )
          |> map(result_status)

        // Assert
        actual_value
        |> should
        |> match_equal([Passed])
        |> require_match("expected the Background to be left out")
      },
    ),

    it("a scenario fails with the message of an undefined step", fn() {
      // Arrange
      let suite =
        gfeature.feature("F", steps.new(initial: Nil), [
          scenario("S", [gfeature.given("missing")]),
        ])

      // Act
      let actual_value =
        runner.new([suite])
        |> run()
        |> get_tests
        |> map(fn(result) { result.failures })

      // Assert
      actual_value
      |> should
      |> match_equal([
        [
          AssertionFailure(
            operator: "step",
            message: "Undefined step: Given missing",
            payload: Some(StepFailure(
              keyword: "Given",
              text: "missing",
              file: None,
              line: None,
              cause: None,
            )),
          ),
        ],
      ])
      |> require_match("an undefined step should fail the scenario")
    }),

    it("a scenario fails with the Error message of a handler", fn() {
      // Arrange
      let registry =
        steps.new(initial: Nil)
        |> steps.given("it breaks", gherkin_step_error)
        |> steps.then("never runs", gherkin_check_ok)
      let suite =
        gfeature.feature("F", registry, [
          scenario("S", [
            gfeature.given("it breaks"),
            gfeature.then("never runs"),
          ]),
        ])

      // Act
      let actual_value =
        runner.new([suite])
        |> run()
        |> get_tests
        |> map(fn(result) { result.failures })

      // Assert
      actual_value
      |> should
      |> match_equal([
        [
          AssertionFailure(
            operator: "step",
            message: "boom",
            payload: Some(StepFailure(
              keyword: "Given",
              text: "it breaks",
              file: None,
              line: None,
              cause: None,
            )),
          ),
        ],
      ])
      |> require_match("a handler Error should fail the scenario")
    }),

    it("a failed check names its step and keeps the matcher failure", fn() {
      // Arrange
      let suite =
        gfeature.feature("F", counter_registry(), [
          scenario("S", [
            gfeature.given("the count is 3"),
            gfeature.then("the count should be 5"),
          ]),
        ])

      // Act
      let failures = flat_map(run_suites([suite]), result_failures)

      // Assert
      failures
      |> should
      |> match_equal([
        AssertionFailure(
          operator: "be_equal",
          message: "the count should match",
          payload: Some(StepFailure(
            keyword: "Then",
            text: "the count should be 5",
            file: None,
            line: None,
            cause: Some(EqualityFailure(actual: "3", expected: "5")),
          )),
        ),
      ])
      |> require_match("the check failure should name its step")
    }),

    it("a check that returns pending stops the scenario as pending", fn() {
      // Arrange
      let registry =
        steps.new(initial: Nil)
        |> steps.then("it is not written yet", gherkin_check_pending)
      let suite =
        gfeature.feature("F", registry, [
          scenario("S", [gfeature.then("it is not written yet")]),
        ])

      // Act
      let statuses = map(run_suites([suite]), result_status)

      // Assert
      statuses
      |> should
      |> match_equal([Pending])
      |> require_match("a pending check should make the scenario pending")
    }),

    it("a step that crashes fails with crash and names its step", fn() {
      // Arrange
      let registry =
        steps.new(initial: Nil)
        |> steps.given("it blows up", gherkin_step_crash)
      let suite =
        gfeature.feature("F", registry, [
          scenario("S", [gfeature.given("it blows up")]),
        ])

      // Act
      let failures = flat_map(run_suites([suite]), result_failures)

      // Assert
      map(failures, crash_summary)
      |> should
      |> match_equal([
        #(
          "crash",
          True,
          Some(StepFailure(
            keyword: "Given",
            text: "it blows up",
            file: None,
            line: None,
            cause: None,
          )),
        ),
      ])
      |> require_match("the crash should name its step")
    }),

    it("a parsed step names its line, also in a Background", fn() {
      // Act
      let failures =
        run_parsed(
          "Feature: F\n  Background:\n    Given missing\n  Scenario: S\n    Then x\n",
          steps.new(initial: Nil),
        )
        |> flat_map(result_failures)

      // Assert
      failures
      |> should
      |> match_equal([
        AssertionFailure(
          operator: "step",
          message: "Undefined step: Given missing",
          payload: Some(StepFailure(
            keyword: "Given",
            text: "missing",
            file: None,
            line: Some(3),
            cause: None,
          )),
        ),
      ])
      |> require_match("the Background step should name line 3")
    }),

    it("a step of a feature file names the file and the line", fn() {
      // Arrange
      let path = "test/tmp/features/step_place.feature"
      let _ =
        write(
          path,
          "Feature: F\n\n  Scenario Outline: S\n    When I add <n>\n    Examples:\n      | n |\n      | 2 |\n",
        )

      // Act
      let failures =
        run_file_at(path, steps.new(initial: Nil))
        |> flat_map(result_failures)

      // Assert
      failures
      |> should
      |> match_equal([
        AssertionFailure(
          operator: "step",
          message: "Undefined step: When I add 2",
          payload: Some(StepFailure(
            keyword: "When",
            text: "I add 2",
            file: Some(path),
            line: Some(4),
            cause: None,
          )),
        ),
      ])
      |> require_match("the step should name the file and line 4")
    }),

    it("a scenario fails with the message of a capture error", fn() {
      // Arrange
      let registry =
        steps.new(initial: Nil)
        |> steps.given("I add {word}", add_an_int_capture)
      let suite =
        gfeature.feature("F", registry, [
          scenario("S", [gfeature.given("I add apples")]),
        ])

      // Act
      let actual_value =
        runner.new([suite])
        |> run()
        |> get_tests
        |> map(result_failure_messages)

      // Assert
      actual_value
      |> should
      |> match_equal([["Capture 0 is the word \"apples\", not an integer"]])
      |> require_match("a capture error should fail the scenario")
    }),

    it("build_with_background runs background and When/And/But steps", fn() {
      // Arrange
      let registry =
        steps.new(initial: Nil)
        |> steps.given("a base", gherkin_step_ok)
        |> steps.when("I act", gherkin_step_ok)
        |> steps.when("I act more", gherkin_step_ok)
        |> steps.when("I do not stop", gherkin_step_ok)
        |> steps.then("it works", gherkin_check_ok)
      let suite =
        build_with_background(
          "F",
          registry,
          background([gfeature.given("a base")]),
          [
            scenario("S", [
              gfeature.when("I act"),
              and("I act more"),
              but("I do not stop"),
              gfeature.then("it works"),
            ]),
          ],
        )

      // Act
      let actual_value =
        runner.new([suite])
        |> run()
        |> get_tests
        |> map(fn(result) { result.status })

      // Assert
      actual_value
      |> should
      |> match_equal([Passed])
      |> require_match("background and scenario steps should all pass")
    }),

    it("given builds an InlineStep with the Given keyword", fn() {
      // Act
      let actual_value = gfeature.given("a thing")

      // Assert
      actual_value
      |> should
      |> match_equal(InlineStep(keyword: Given, text: "a thing"))
      |> require_match("given should use the Given keyword")
    }),

    it("when builds an InlineStep with the When keyword", fn() {
      // Act
      let actual_value = gfeature.when("I act")

      // Assert
      actual_value
      |> should
      |> match_equal(InlineStep(keyword: When, text: "I act"))
      |> require_match("when should use the When keyword")
    }),

    it("then builds an InlineStep with the Then keyword", fn() {
      // Act
      let actual_value = gfeature.then("it works")

      // Assert
      actual_value
      |> should
      |> match_equal(InlineStep(keyword: Then, text: "it works"))
      |> require_match("then should use the Then keyword")
    }),

    it("and builds an InlineStep with the And keyword", fn() {
      // Act
      let actual_value = and("more")

      // Assert
      actual_value
      |> should
      |> match_equal(InlineStep(keyword: And, text: "more"))
      |> require_match("and should use the And keyword")
    }),

    it("but builds an InlineStep with the But keyword", fn() {
      // Act
      let actual_value = but("not this")

      // Assert
      actual_value
      |> should
      |> match_equal(InlineStep(keyword: But, text: "not this"))
      |> require_match("but should use the But keyword")
    }),

    it("a hand-built InlineStep runs the handler of its keyword", fn() {
      // Arrange
      let registry =
        steps.new(initial: Nil)
        |> steps.then("it works", gherkin_check_ok)
      let suite =
        gfeature.feature("F", registry, [
          scenario("S", [
            InlineStep(keyword: Then, text: "it works"),
          ]),
        ])

      // Act
      let actual_value =
        runner.new([suite])
        |> run()
        |> get_tests
        |> map(fn(result) { result.status })

      // Assert
      actual_value
      |> should
      |> match_equal([Passed])
      |> require_match("a hand-built Then step should match the Then handler")
    }),
    it("asterisk builds an InlineStep with the Asterisk keyword", fn() {
      // Act
      let actual_value = asterisk("I pack a passport")

      // Assert
      actual_value
      |> should
      |> match_equal(InlineStep(keyword: Asterisk, text: "I pack a passport"))
      |> require_match("asterisk should use the Asterisk keyword")
    }),

    it("a * step runs the handler of the phase before it", fn() {
      // Arrange
      let registry =
        steps.new(initial: Nil)
        |> steps.given("a trip", gherkin_step_ok)
        |> steps.given("I pack a passport", gherkin_step_ok)
      let suite =
        gfeature.feature("F", registry, [
          scenario("S", [
            gfeature.given("a trip"),
            asterisk("I pack a passport"),
          ]),
        ])

      // Act
      let actual_value =
        runner.new([suite])
        |> run()
        |> get_tests
        |> map(fn(result) { result.status })

      // Assert
      actual_value
      |> should
      |> match_equal([Passed])
      |> require_match("a * step after Given should match a Given handler")
    }),

    it(
      "a scenario that starts with And continues the last Background step",
      fn() {
        // Arrange
        let registry =
          steps.new(initial: Nil)
          |> steps.given("a base", gherkin_step_ok)
          |> steps.given("another base", gherkin_step_ok)
        let suite =
          build_with_background(
            "F",
            registry,
            background([gfeature.given("a base")]),
            [scenario("S", [and("another base")])],
          )

        // Act
        let actual_value =
          runner.new([suite])
          |> run()
          |> get_tests
          |> map(fn(result) { result.status })

        // Assert
        actual_value
        |> should
        |> match_equal([Passed])
        |> require_match("a leading And should take the Given phase")
      },
    ),

    it("a parsed scenario that starts with And continues the Background", fn() {
      // Arrange
      let registry =
        steps.new(initial: Nil)
        |> steps.given("a base", gherkin_step_ok)
        |> steps.given("another base", gherkin_step_ok)

      // Act
      let actual_value =
        run_parsed(
          "Feature: F\nBackground:\n  Given a base\nScenario: S\n  And another base\n",
          registry,
        )
        |> map(fn(result) { result.status })

      // Assert
      actual_value
      |> should
      |> match_equal([Passed])
      |> require_match("a leading And should take the Given phase")
    }),

    it("an inline scenario that starts with And fails with no Background", fn() {
      // Arrange
      let registry =
        steps.new(initial: Nil)
        |> steps.given("a base", gherkin_step_ok)
      let suite =
        gfeature.feature("F", registry, [
          scenario("S", [and("a base")]),
        ])

      // Act
      let actual_value =
        runner.new([suite])
        |> run()
        |> get_tests
        |> map(fn(result) { result.failures })

      // Assert
      actual_value
      |> should
      |> match_equal([
        [
          AssertionFailure(
            operator: "step",
            message: "\"And a base\" has no step before it. And, But and * take the phase of the step before them, so the first step of a Background, or of a Scenario with no Background steps, must use Given, When or Then.",
            payload: Some(StepFailure(
              keyword: "And",
              text: "a base",
              file: None,
              line: None,
              cause: None,
            )),
          ),
        ],
      ])
      |> require_match("a leading And should fail the scenario")
    }),

    it("an inline Background that starts with But fails the scenario", fn() {
      // Arrange
      let registry =
        steps.new(initial: Nil)
        |> steps.given("a base", gherkin_step_ok)
      let suite =
        build_with_background("F", registry, background([but("a base")]), [
          scenario("S", [gfeature.given("a base")]),
        ])

      // Act
      let actual_value =
        runner.new([suite])
        |> run()
        |> get_tests
        |> map(fn(result) { result.failures })

      // Assert
      actual_value
      |> should
      |> match_equal([
        [
          AssertionFailure(
            operator: "step",
            message: "\"But a base\" has no step before it. And, But and * take the phase of the step before them, so the first step of a Background, or of a Scenario with no Background steps, must use Given, When or Then.",
            payload: Some(StepFailure(
              keyword: "But",
              text: "a base",
              file: None,
              line: None,
              cause: None,
            )),
          ),
        ],
      ])
      |> require_match("a leading But in a Background should fail the scenario")
    }),

    it("an Action gives its state to the next step", fn() {
      // Arrange
      let suite =
        gfeature.feature("F", counter_registry(), [
          scenario("S", [
            gfeature.given("the count is 3"),
            gfeature.when("I add 2"),
            gfeature.then("the count should be 5"),
          ]),
        ])

      // Act
      let actual_value =
        run_suites([suite])
        |> map(result_status)

      // Assert
      actual_value
      |> should
      |> match_equal([Passed])
      |> require_match("the state should go from Given to When to Then")
    }),

    it("each scenario starts from the initial state", fn() {
      // Arrange
      let registry =
        steps.new(initial: 10)
        |> steps.then("the count should be {int}", expect_count)
      let suite =
        gfeature.feature("F", registry, [
          scenario("S", [gfeature.then("the count should be 10")]),
        ])

      // Act
      let actual_value =
        run_suites([suite])
        |> map(result_status)

      // Assert
      actual_value
      |> should
      |> match_equal([Passed])
      |> require_match("the scenario should start from the initial state")
    }),

    it("two scenarios that run in parallel do not share state", fn() {
      // Arrange
      let suite =
        gfeature.feature("F", counter_registry(), [
          scenario("First", [
            gfeature.when("I add 2"),
            gfeature.then("the count should be 2"),
          ]),
          scenario("Second", [
            gfeature.when("I add 3"),
            gfeature.then("the count should be 3"),
          ]),
        ])

      // Act
      let actual_value =
        runner.new([suite])
        |> set_max_concurrency(2)
        |> silent
        |> run()
        |> get_tests
        |> map(result_status)

      // Assert
      actual_value
      |> should
      |> match_equal([Passed, Passed])
      |> require_match("each scenario should have its own state")
    }),

    it("a Check that fails gives its message to the scenario", fn() {
      // Arrange
      let suite =
        gfeature.feature("F", counter_registry(), [
          scenario("S", [
            gfeature.given("the count is 3"),
            gfeature.then("the count should be 9"),
          ]),
        ])

      // Act
      let actual_value =
        run_suites([suite])
        |> map(result_failure_messages)

      // Assert
      actual_value
      |> should
      |> match_equal([["the count should match"]])
      |> require_match("the Check message should fail the scenario")
    }),

    it("the Background state goes to the scenario", fn() {
      // Arrange
      let suite =
        build_with_background(
          "F",
          counter_registry(),
          background([gfeature.given("the count is 4")]),
          [
            scenario("S", [
              gfeature.when("I add 1"),
              gfeature.then("the count should be 5"),
            ]),
          ],
        )

      // Act
      let actual_value =
        run_suites([suite])
        |> map(result_status)

      // Assert
      actual_value
      |> should
      |> match_equal([Passed])
      |> require_match("the Background state should reach the scenario")
    }),

    it("an Action Error fails the scenario and stops it", fn() {
      // Arrange
      let registry =
        counter_registry()
        |> steps.when("the shop is closed", close_shop)
        |> steps.then("never runs", check_never_runs)
      let suite =
        gfeature.feature("F", registry, [
          scenario("S", [
            gfeature.when("the shop is closed"),
            gfeature.then("never runs"),
          ]),
        ])

      // Act
      let actual_value =
        run_suites([suite])
        |> map(result_failure_messages)

      // Assert
      actual_value
      |> should
      |> match_equal([["the shop is closed"]])
      |> require_match("the Action Error should fail the scenario")
    }),

    it("a step gets the id of its scenario", fn() {
      // Arrange
      let registry =
        steps.new(initial: 0)
        |> steps.then("the id is right", fail_with_scenario_id)
      let suite =
        gfeature.feature("F", registry, [
          scenario("S", [gfeature.then("the id is right")]),
        ])

      // Act
      let actual_value =
        run_suites([suite])
        |> scenario_id_check("F::S#")

      // Assert
      actual_value
      |> should
      |> match_equal(#([True], 1))
      |> require_match("the step context should hold the scenario id")
    }),

    it(
      "two scenarios with the same name in one feature get different ids",
      fn() {
        // Arrange
        let suite =
          gfeature.feature("F", scenario_id_registry(), [
            scenario("S", [gfeature.then("the id is right")]),
            scenario("S", [gfeature.then("the id is right")]),
          ])

        // Act
        let actual_value =
          run_suites([suite])
          |> scenario_id_check("F::S#")

        // Assert
        actual_value
        |> should
        |> match_equal(#([True, True], 2))
        |> require_match("each scenario should get its own id")
      },
    ),

    it("scenarios with the same name in two features get different ids", fn() {
      // Arrange
      let first =
        gfeature.feature("F", scenario_id_registry(), [
          scenario("S", [gfeature.then("the id is right")]),
        ])
      let second =
        gfeature.feature("F", scenario_id_registry(), [
          scenario("S", [gfeature.then("the id is right")]),
        ])

      // Act
      let actual_value =
        run_suites([first, second])
        |> scenario_id_check("F::S#")

      // Assert
      actual_value
      |> should
      |> match_equal(#([True, True], 2))
      |> require_match("each feature should give its scenario its own id")
    }),

    it("one feature built as two suites gives different ids", fn() {
      // Arrange
      let content = "Feature: F\n  Scenario: S\n    Then the id is right\n"
      let registry = scenario_id_registry()

      // Act
      let actual_value =
        append(run_parsed(content, registry), run_parsed(content, registry))
        |> scenario_id_check("F::S#")

      // Assert
      actual_value
      |> should
      |> match_equal(#([True, True], 2))
      |> require_match("each built suite should give its scenario its own id")
    }),

    it("a feature suite runs with a unit suite in one runner", fn() {
      // Arrange
      let feature_suite =
        gfeature.feature("F", counter_registry(), [
          scenario("S", [gfeature.then("the count should be 0")]),
        ])
      let unit_suite =
        describe("U", [
          it("passes", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])

      // Act
      let actual_value =
        run_suites([feature_suite, unit_suite])
        |> map(result_status)

      // Assert
      actual_value
      |> should
      |> match_equal([Passed, Passed])
      |> require_match("both suites should run")
    }),

    it("a registry with a duplicate step definition fails every scenario", fn() {
      // Arrange
      let registry =
        steps.new(initial: Nil)
        |> steps.then("it works", gherkin_check_ok)
        |> steps.then("it works", gherkin_check_ok)
      let suite = gfeature.feature("F", registry, [scenario("S", [])])

      // Act
      let actual_value =
        runner.new([suite])
        |> run()
        |> get_tests
        |> map(fn(result) { result.failures })

      // Assert
      actual_value
      |> should
      |> match_equal([
        [
          AssertionFailure(
            operator: "step",
            message: "Duplicate step definition: Then \"it works\" is already defined. Each pattern can have one definition for each of Given, When and Then.",
            payload: None,
          ),
        ],
      ])
      |> require_match("a duplicate should fail a scenario with no steps too")
    }),
  ])
}

fn run_suites(suites: List(TestSuite)) -> List(TestResult) {
  runner.new(suites)
  |> silent
  |> run()
  |> get_tests
}

fn counter_registry() -> StepRegistry(Int) {
  steps.new(initial: 0)
  |> steps.given("the count is {int}", set_count)
  |> steps.when("I add {int}", add_to_count)
  |> steps.then("the count should be {int}", expect_count)
}

fn set_count(_count: Int, context: StepContext) -> Result(Int, String) {
  get_int(context.captures, 0) |> result.map_error(format_step_error)
}

fn add_to_count(count: Int, context: StepContext) -> Result(Int, String) {
  use amount <- result.try(
    get_int(context.captures, 0) |> result.map_error(format_step_error),
  )
  Ok(count + amount)
}

fn expect_count(
  count: Int,
  context: StepContext,
) -> Result(AssertionResult, String) {
  use expected <- result.try(
    get_int(context.captures, 0) |> result.map_error(format_step_error),
  )
  count
  |> should
  |> match_equal(expected)
  |> require_match("the count should match")
}

fn close_shop(_count: Int, _context: StepContext) -> Result(Int, String) {
  Error("the shop is closed")
}

fn check_never_runs(
  _count: Int,
  _context: StepContext,
) -> Result(AssertionResult, String) {
  Error("this step should not run")
}

fn scenario_id_registry() -> StepRegistry(Nil) {
  steps.new(initial: Nil)
  |> steps.then("the id is right", fail_with_scenario_id)
}

/// For each result: whether the id that the step got is the id in the
/// result kind, starts with `prefix` and ends with a positive number. Also
/// the count of different ids.
fn scenario_id_check(
  results: List(TestResult),
  prefix: String,
) -> #(List(Bool), Int) {
  let ids = map(results, step_scenario_id)
  #(map(results, has_scenario_id_shape(_, prefix)), list.length(unique(ids)))
}

fn step_scenario_id(result: TestResult) -> String {
  concat(result_failure_messages(result))
}

fn has_scenario_id_shape(result: TestResult, prefix: String) -> Bool {
  let id = step_scenario_id(result)
  case result.kind {
    GherkinScenario(scenario_id: kind_id, rule: None, ..) if kind_id == id ->
      has_number_after(id, prefix)
    _ -> False
  }
}

fn has_number_after(id: String, prefix: String) -> Bool {
  starts_with(id, prefix)
  && is_positive_number(drop_start(id, string.length(prefix)))
}

fn is_positive_number(text: String) -> Bool {
  parse(text)
  |> result.map(is_above_zero)
  |> result.unwrap(False)
}

fn is_above_zero(number: Int) -> Bool {
  number > 0
}

fn fail_with_scenario_id(
  _count: a,
  context: StepContext,
) -> Result(AssertionResult, String) {
  Error(context.scenario_id)
}

fn run_parsed(
  content: String,
  registry: StepRegistry(Nil),
) -> List(TestResult) {
  case parse_string(content) {
    Ok(feature) ->
      runner.new([
        build_feature_suite(registry: registry, feature: feature),
      ])
      |> run()
      |> get_tests
    Error(reason) -> panic as parse_error_to_string(reason)
  }
}

const conformance_directory = "test/fixtures/gherkin_conformance/good/"

fn run_file(path: String, registry: StepRegistry(Nil)) -> List(TestResult) {
  case parse_file(path) {
    Ok(feature) ->
      runner.new([
        build_feature_suite(registry: registry, feature: feature),
      ])
      |> run()
      |> get_tests
    Error(reason) -> panic as feature_file_error_to_string(reason)
  }
}

fn expect_both_arguments(
  _state: Nil,
  context: StepContext,
) -> Result(Nil, String) {
  case context.table, context.doc_string {
    Some([["id", "name"], ["1", "bob"]]), Some("hello") -> Ok(Nil)
    table, doc_string ->
      Error(
        "unexpected arguments: " <> inspect(table) <> " " <> inspect(doc_string),
      )
  }
}

fn fail_with_doc_string(
  _state: Nil,
  context: StepContext,
) -> Result(Nil, String) {
  case context.doc_string {
    Some(content) -> Error(content)
    None -> Ok(Nil)
  }
}

fn fail_with_table(_state: Nil, context: StepContext) -> Result(Nil, String) {
  case context.table {
    Some(rows) -> Error(join(flatten(rows), ","))
    None -> Ok(Nil)
  }
}

fn result_failures(result: TestResult) -> List(AssertionFailure) {
  result.failures
}

fn result_failure_messages(result: TestResult) -> List(String) {
  map(result.failures, failure_message)
}

fn failure_message(failure: AssertionFailure) -> String {
  failure.message
}

fn add_an_int_capture(
  _state: Nil,
  context: StepContext,
) -> Result(Nil, String) {
  use _count <- result.try(
    get_int(context.captures, 0) |> result.map_error(format_step_error),
  )
  Ok(Nil)
}

fn gherkin_step_error(
  _state: Nil,
  _context: StepContext,
) -> Result(Nil, String) {
  Error("boom")
}

fn expect_table(_state: Nil, context: StepContext) -> Result(Nil, String) {
  case context.table {
    Some([["a", "b"]]) -> Ok(Nil)
    other -> Error("unexpected table: " <> inspect(other))
  }
}

fn expect_doc_string(
  _state: Nil,
  context: StepContext,
) -> Result(AssertionResult, String) {
  case context.doc_string {
    Some("hello") -> Ok(AssertionOk)
    other -> Error("unexpected doc string: " <> inspect(other))
  }
}

fn gherkin_check_ok(
  _state: Nil,
  _context: StepContext,
) -> Result(AssertionResult, String) {
  Ok(AssertionOk)
}

fn gherkin_step_ok(_state: Nil, _context: StepContext) -> Result(Nil, String) {
  Ok(Nil)
}

fn run_parsed_filtered(
  content: String,
  registry: StepRegistry(Nil),
  predicate: fn(TestInfo) -> Bool,
) -> List(TestResult) {
  case parse_string(content) {
    Ok(feature) ->
      runner.new([
        build_feature_suite(registry: registry, feature: feature),
      ])
      |> set_test_filter(predicate)
      |> run()
      |> get_tests
    Error(reason) -> panic as parse_error_to_string(reason)
  }
}

fn has_rule_tag(info: TestInfo) -> Bool {
  list.contains(info.tags, "r")
}

fn has_feature_tag(info: TestInfo) -> Bool {
  list.contains(info.tags, "f")
}

fn rules_feature() -> String {
  "@f
Feature: F
  Background:
    Given feature setup

  @outside
  Scenario: Outside
    Then done

  @r
  Rule: Stock
    Background:
      And rule setup

    @sell
    Scenario: Sell
      Then done

  Rule:
    Scenario: Nameless
      Then done
"
}

fn rules_registry() -> StepRegistry(Nil) {
  steps.new(initial: Nil)
  |> steps.given("feature setup", gherkin_step_ok)
  |> steps.given("rule setup", gherkin_step_ok)
  |> steps.then("done", gherkin_check_ok)
}

fn examples_feature() -> String {
  "Feature: F
  @o
  Scenario Outline: O
    Given the value is <n>

    @small
    Examples: Small
      | n |
      | 1 |
      | 2 |

    Examples: Empty

    @big
    Examples:
      | n |
      | 3 |
"
}

fn examples_registry() -> StepRegistry(Nil) {
  steps.new(initial: Nil)
  |> steps.given("the value is {int}", gherkin_step_ok)
}

fn group_and_name(result: TestResult) -> #(List(String), String) {
  #(result.groups, result.name)
}

fn result_name(result: TestResult) -> String {
  result.name
}

fn result_tags(result: TestResult) -> List(String) {
  result.tags
}

fn result_status(result: TestResult) -> Status {
  result.status
}

fn name_path_and_status(result: TestResult) -> #(String, Status) {
  #(scenario_name_path(result), result.status)
}

/// The scenario id of a Gherkin result without its `#<number>` end: the
/// Feature, Rule and scenario names joined with `::`. Another kind gives
/// `""`.
fn scenario_name_path(result: TestResult) -> String {
  case result.kind {
    GherkinScenario(scenario_id: id, ..) -> without_number(id)
    _ -> ""
  }
}

/// The result with a duration of 0, so the report has no duration text.
fn without_duration(result: TestResult) -> TestResult {
  TestResult(..result, duration_ms: 0)
}

/// The Rule in the kind of a Gherkin result. Another kind gives `None`.
fn scenario_rule(result: TestResult) -> Option(String) {
  case result.kind {
    GherkinScenario(rule: rule, ..) -> rule
    _ -> None
  }
}

fn without_number(id: String) -> String {
  let parts = split(id, "#")
  take(parts, list.length(parts) - 1)
  |> join("#")
}

/// The operator, whether the message has the panic text, and the payload.
fn crash_summary(
  failure: AssertionFailure,
) -> #(String, Bool, Option(FailurePayload)) {
  #(
    failure.operator,
    string.contains(failure.message, "the step blew up"),
    failure.payload,
  )
}

fn gherkin_step_crash(
  _state: Nil,
  _context: StepContext,
) -> Result(Nil, String) {
  panic as "the step blew up"
}

fn run_file_at(path: String, registry: StepRegistry(Nil)) -> List(TestResult) {
  case parse_file(path) {
    Ok(feature) ->
      runner.new([
        build_feature_suite(registry: registry, feature: feature),
      ])
      |> silent
      |> run()
      |> get_tests
    Error(reason) -> panic as feature_file_error_to_string(reason)
  }
}

fn gherkin_check_pending(
  _state: Nil,
  _context: StepContext,
) -> Result(AssertionResult, String) {
  Ok(AssertionPending)
}

fn assert_scenario(results: List(TestResult)) {
  case results {
    [
      TestResult(
        name: "Scenario 1",
        groups: _,
        status: Passed,
        duration_ms: _,
        tags: _,
        failures: _,
        kind: _,
      ),
    ] -> Ok(AssertionOk)
    _ -> Ok(build_failure("unexpected results"))
  }
}

fn assert_scenario_tags(results: List(TestResult)) {
  case results {
    [
      TestResult(
        name: _,
        groups: _,
        status: _,
        duration_ms: _,
        tags: tags,
        failures: _,
        kind: _,
      ),
    ] ->
      tags
      |> should
      |> match_equal(["smoke"])
      |> require_match("scenario tags should appear in result")
    _ -> Ok(build_failure("unexpected results"))
  }
}
