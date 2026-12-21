//// A Gherkin registry whose scenarios start from the value of a setup:
//// `steps.new_with_setup`.

import dream_test/file.{write}
import dream_test/gherkin/discover.{features, load_feature_suite, set_registry}
import dream_test/gherkin/feature.{feature, given, scenario, then, when}
import dream_test/gherkin/parser.{parse_string}
import dream_test/gherkin/steps.{
  type StepContext, type StepRegistry, Group, Node, Scenarios, build_suite,
  create_with_setup, format_step_error, get_int,
}
import dream_test/gherkin/types as gherkin_types
import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/runner.{set_max_concurrency, set_test_filter, silent}
import dream_test/suite.{type TestSuite, join}
import dream_test/types.{
  type AssertionFailure, type RunReport, type Status, type TestInfo,
  type TestResult, AssertionFailure, Failed, GherkinScenario, Passed,
  SetupFailed, get_full_name, get_tests,
}
import dream_test/unit.{describe, it}
import dream_test/unit_context.{before_each}
import gleam/erlang/process.{type Subject, new_subject, receive, send}
import gleam/int.{to_string}
import gleam/list.{map, reverse}
import gleam/option.{None}
import gleam/result

pub fn tests() {
  describe("steps.create_with_setup", [
    it("runs the setup once; each scenario starts from its value", fn() {
      // Arrange
      let events = new_subject()
      let report = run([counter_feature(counter_steps(events, Ok(10)))])

      // Act
      let actual_value = #(statuses(report), receive_all(events, []))

      // Assert
      actual_value
      |> should
      |> match_equal(
        #(
          [
            #(["Counter", "adds one"], Passed),
            #(["Counter", "adds two"], Passed),
          ],
          ["setup", "teardown got 10"],
        ),
      )
      |> require_match("each scenario should start from 10")
    }),

    it("does not run the setup when no scenario runs", fn() {
      // Arrange
      let events = new_subject()
      let report =
        runner.new([
          counter_feature(counter_steps(events, Ok(10))),
          describe("plain", [
            it("passes", fn() {
              // Act
              let outcome = succeed()

              // Assert
              Ok(outcome)
            }),
          ]),
        ])
        |> set_test_filter(is_unit)
        |> silent()
        |> runner.run()

      // Act
      let actual_value = #(statuses(report), receive_all(events, []))

      // Assert
      actual_value
      |> should
      |> match_equal(#([#(["plain", "passes"], Passed)], []))
      |> require_match("the setup should not run")
    }),

    it("a setup error gives SetupFailed to each scenario", fn() {
      // Arrange
      let events = new_subject()
      let report =
        run([counter_feature(counter_steps(events, Error("no counter")))])

      // Act
      let actual_value = #(failures(report), receive_all(events, []))

      // Assert
      actual_value
      |> should
      |> match_equal(
        #(
          [
            #(["Counter", "adds one"], SetupFailed, [failure("no counter")]),
            #(["Counter", "adds two"], SetupFailed, [failure("no counter")]),
          ],
          ["setup"],
        ),
      )
      |> require_match("no scenario should run and no teardown")
    }),

    it("build_suite gives each test the state of a registry from new", fn() {
      // Act
      let actual_value =
        run([
          build_suite(
            registry: steps.new(initial: 7),
            name: "start",
            tags: [],
            tests: [Node(unit_context.it("gets 7", assert_seven))],
          ),
        ])
        |> statuses

      // Assert
      actual_value
      |> should
      |> match_equal([#(["start", "gets 7"], Passed)])
      |> require_match("the test should start from 7")
    }),

    it("build_suite gives each test the value of the setup", fn() {
      // Arrange
      let events = new_subject()
      let report =
        run([
          build_suite(
            registry: counter_steps(events, Ok(7)),
            name: "start",
            tags: [],
            tests: [Node(unit_context.it("gets 7", assert_seven))],
          ),
        ])

      // Act
      let actual_value = #(statuses(report), receive_all(events, []))

      // Assert
      actual_value
      |> should
      |> match_equal(
        #([#(["start", "gets 7"], Passed)], ["setup", "teardown got 7"]),
      )
      |> require_match("the test should start from the setup value")
    }),

    it("build_suite runs every kind of child under one setup", fn() {
      // Arrange
      // Feature, Scenarios, a Group with a tag that holds a
      // Feature, and Node with a unit_context.it and a
      // before_each. The setup runs one time; before_each runs before each
      // of the four tests. The tests
      // directly in the suite run before the tests of its groups.
      let events = new_subject()
      let registry = counter_steps(events, Ok(10))
      let report =
        run([
          build_suite(registry: registry, name: "Shop", tags: [], tests: [
            Node(before_each(fn(value) { record_before_each(events, value) })),
            steps.Feature(counter_parsed("Cart")),
            Scenarios(counter_parsed("Stock")),
            Group(name: "Billing", tags: ["billing"], tests: [
              steps.Feature(counter_parsed("Invoice")),
            ]),
            Node(unit_context.it("gets 10", assert_ten)),
          ]),
        ])

      // Act
      let actual_value = #(
        map(get_tests(report), full_name_status_and_tags),
        receive_all(events, []),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(
        #(
          [
            #(["Shop", "adds one"], Passed, []),
            #(["Shop", "gets 10"], Passed, []),
            #(["Shop", "Cart", "adds one"], Passed, []),
            #(["Shop", "Billing", "Invoice", "adds one"], Passed, ["billing"]),
          ],
          [
            "setup",
            "before_each",
            "before_each",
            "before_each",
            "before_each",
            "teardown got 10",
          ],
        ),
      )
      |> require_match("one setup should serve every child")
    }),

    it("two registries in two joined suites each set up their own", fn() {
      // Arrange
      let cart_events = new_subject()
      let stock_events = new_subject()
      let report =
        run([
          join(name: "all", suites: [
            build_suite(
              registry: counter_steps(cart_events, Ok(10)),
              name: "Cart suite",
              tags: [],
              tests: [steps.Feature(counter_parsed("Cart"))],
            ),
            build_suite(
              registry: counter_steps(stock_events, Ok(10)),
              name: "Stock suite",
              tags: [],
              tests: [steps.Feature(counter_parsed("Stock"))],
            ),
          ]),
        ])

      // Act
      let actual_value = #(
        statuses(report),
        receive_all(cart_events, []),
        receive_all(stock_events, []),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(
        #(
          [
            #(["Cart suite", "Cart", "adds one"], Passed),
            #(["Stock suite", "Stock", "adds one"], Passed),
          ],
          ["setup", "teardown got 10"],
          ["setup", "teardown got 10"],
        ),
      )
      |> require_match("each registry should set up once for its features")
    }),

    it(
      "a Feature whose steps are in another registry has undefined steps",
      fn() {
        // Arrange
        // The nearest misuse that compiles: both Features under the registry
        // of the counter. The Feature of the shop uses steps that only another
        // registry has, so its scenario fails; it does not run silently.
        let events = new_subject()
        let report =
          run([
            build_suite(
              registry: counter_steps(events, Ok(10)),
              name: "Shop",
              tags: [],
              tests: [
                steps.Feature(counter_parsed("Cart")),
                steps.Feature(shop_parsed()),
              ],
            ),
          ])

        // Act
        let actual_value = map(get_tests(report), full_name_status_and_messages)

        // Assert
        actual_value
        |> should
        |> match_equal([
          #(["Shop", "Cart", "adds one"], Passed, []),
          #(["Shop", "Shelf", "opens"], Failed, [
            "Undefined step: Given the shop opens",
          ]),
        ])
        |> require_match("a step of another registry should be undefined")
      },
    ),

    it("discover.load_feature_suite runs the setup once for all files", fn() {
      // Arrange
      let events = new_subject()
      write_counter_file("setup_a")
      write_counter_file("setup_b")
      let report =
        run([
          features("test/tmp/features/setup_[ab].feature")
          |> set_registry(counter_steps(events, Ok(10)))
          |> load_feature_suite("Features"),
        ])

      // Act
      let actual_value = #(statuses(report), receive_all(events, []))

      // Assert
      actual_value
      |> should
      |> match_equal(
        #(
          [
            #(["Features", "setup_a", "adds one"], Passed),
            #(["Features", "setup_b", "adds one"], Passed),
          ],
          ["setup", "teardown got 10"],
        ),
      )
      |> require_match("one setup should serve both files")
    }),

    it(
      "discover.load_feature_suite runs a parse error test without the setup",
      fn() {
        // Arrange
        let events = new_subject()
        write_counter_file("setup_good")
        let _ = write("test/tmp/features/setup_bad.feature", "NOT\n")
        let report =
          runner.new([
            features("test/tmp/features/setup_{good,bad}.feature")
            |> set_registry(counter_steps(events, Ok(10)))
            |> load_feature_suite("Features"),
          ])
          |> set_test_filter(is_unit)
          |> silent()
          |> runner.run()

        // Act
        let actual_value = #(
          map(statuses(report), status_of),
          receive_all(events, []),
        )

        // Assert
        actual_value
        |> should
        |> match_equal(#([Failed], []))
        |> require_match("the parse error should fail without the setup")
      },
    ),
  ])
}

/// A registry whose setup sends `setup` and gives `start`.
fn counter_steps(
  events: Subject(String),
  start: Result(Int, String),
) -> StepRegistry(Int) {
  create_with_setup(
    setup: fn() { send_and_give(events, start) },
    teardown: fn(value: Int) { send_teardown(events, value) },
  )
  |> steps.given("the counter starts", keep)
  |> steps.when("I add {int}", add)
  |> steps.then("the counter is {int}", counter_is)
}

fn counter_feature(registry: StepRegistry(Int)) -> TestSuite {
  feature("Counter", registry, [
    scenario("adds one", [
      given("the counter starts"),
      when("I add 1"),
      then("the counter is 11"),
    ]),
    scenario("adds two", [
      given("the counter starts"),
      when("I add 2"),
      then("the counter is 12"),
    ]),
  ])
}

/// The parsed Feature named `name` with one scenario.
fn counter_parsed(name: String) -> gherkin_types.Feature {
  let assert Ok(parsed) = parse_string(counter_text(name))
  parsed
}

/// A Feature whose step only another registry has.
fn shop_parsed() -> gherkin_types.Feature {
  let assert Ok(parsed) =
    parse_string("Feature: Shelf\nScenario: opens\n  Given the shop opens\n")
  parsed
}

fn record_before_each(
  events: Subject(String),
  value: Int,
) -> Result(Int, String) {
  send(events, "before_each")
  Ok(value)
}

fn assert_ten(value: Int) {
  // Act
  let actual_value = value

  // Assert
  actual_value
  |> should
  |> match_equal(10)
  |> require_match("the state should be 10")
}

fn full_name_status_and_tags(
  result: TestResult,
) -> #(List(String), Status, List(String)) {
  #(get_full_name(result.groups, result.name), result.status, result.tags)
}

fn full_name_status_and_messages(
  result: TestResult,
) -> #(List(String), Status, List(String)) {
  #(
    get_full_name(result.groups, result.name),
    result.status,
    map(result.failures, failure_message),
  )
}

fn failure_message(failure: AssertionFailure) -> String {
  failure.message
}

fn counter_text(name: String) -> String {
  "Feature: "
  <> name
  <> "\nScenario: adds one\n  Given the counter starts\n  When I add 1\n  Then the counter is 11\n"
}

fn write_counter_file(name: String) -> Nil {
  let _ = write("test/tmp/features/" <> name <> ".feature", counter_text(name))
  Nil
}

fn assert_seven(value: Int) {
  // Act
  let actual_value = value

  // Assert
  actual_value
  |> should
  |> match_equal(7)
  |> require_match("the state should be 7")
}

fn keep(value: Int, _context: StepContext) -> Result(Int, String) {
  Ok(value)
}

fn add(value: Int, context: StepContext) -> Result(Int, String) {
  use amount <- result.try(
    get_int(context.captures, 0) |> result.map_error(format_step_error),
  )
  Ok(value + amount)
}

fn counter_is(value: Int, context: StepContext) {
  use expected <- result.try(
    get_int(context.captures, 0) |> result.map_error(format_step_error),
  )
  value
  |> should
  |> match_equal(expected)
  |> require_match("the counter should match")
}

fn send_and_give(
  events: Subject(String),
  start: Result(Int, String),
) -> Result(Int, String) {
  send(events, "setup")
  start
}

fn send_teardown(events: Subject(String), value: Int) -> Result(Nil, String) {
  send(events, "teardown got " <> to_string(value))
  Ok(Nil)
}

fn is_unit(info: TestInfo) -> Bool {
  case info.kind {
    GherkinScenario(..) -> False
    _ -> True
  }
}

fn run(suites: List(TestSuite)) -> RunReport {
  runner.new(suites)
  |> set_max_concurrency(1)
  |> silent()
  |> runner.run()
}

fn failure(message: String) -> AssertionFailure {
  AssertionFailure(operator: "context setup", message: message, payload: None)
}

fn statuses(report: RunReport) -> List(#(List(String), Status)) {
  map(get_tests(report), full_name_and_status)
}

fn status_of(entry: #(List(String), Status)) -> Status {
  entry.1
}

fn full_name_and_status(result: TestResult) -> #(List(String), Status) {
  #(get_full_name(result.groups, result.name), result.status)
}

fn failures(
  report: RunReport,
) -> List(#(List(String), Status, List(AssertionFailure))) {
  map(get_tests(report), full_name_status_and_failures)
}

fn full_name_status_and_failures(
  result: TestResult,
) -> #(List(String), Status, List(AssertionFailure)) {
  #(get_full_name(result.groups, result.name), result.status, result.failures)
}

fn receive_all(
  subject: Subject(String),
  received_rev: List(String),
) -> List(String) {
  case receive(subject, 0) {
    Ok(item) -> receive_all(subject, [item, ..received_rev])
    Error(Nil) -> reverse(received_rev)
  }
}
