import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/runner.{
  add_before_each_suite, add_before_each_test, new, run, set_max_concurrency,
  set_test_filter, silent,
}
import dream_test/suite.{
  type TestSuite, build_from_tree, group, join, set_source,
}
import dream_test/types.{
  type Status, type SuiteInfo, type TestInfo, type TestResult, AssertionOk,
  NoInput, Passed, Test, Unit, get_full_name, get_tests, tree,
}
import dream_test/unit.{before_all, describe, it}
import dream_test/unit_context
import fixtures/suite_progress.{run_with_progress}
import gleam/erlang/process.{type Subject, new_subject, receive, send}
import gleam/list.{map, reverse}
import gleam/option.{type Option, None, Some}

pub fn tests() {
  describe("dream_test/suite", [
    it(
      "build_from_tree makes a suite with the name and tests of the tree",
      fn() {
        // Arrange
        let made = number_suite()

        // Act
        let actual_value = #(
          suite.name(made),
          map(suite.tests(made), full_name),
        )

        // Assert
        actual_value
        |> should
        |> match_equal(#("number", [["number", "gets 41"]]))
        |> require_match("the suite should hold the tree")
      },
    ),

    it("build_from_tree gives each test the initial value of the tree", fn() {
      // Act
      let actual_value = run_all([number_suite()])

      // Assert
      actual_value
      |> should
      |> match_equal([#(["number", "gets 41"], Passed)])
      |> require_match("the test should get 41")
    }),

    it("group puts each suite in a group with its own context", fn() {
      // Arrange
      let grouped = group(name: "all", suites: [plain_suite(), number_suite()])

      // Act
      let actual_value = #(suite.name(grouped), run_all([grouped]))

      // Assert
      actual_value
      |> should
      |> match_equal(
        #("all", [
          #(["all", "plain", "passes"], Passed),
          #(["all", "number", "gets 41"], Passed),
        ]),
      )
      |> require_match("each suite should run inside the group")
    }),

    it("group gives the group name to the runner hooks", fn() {
      // Arrange
      let names = new_subject()
      new([
        group(name: "all", suites: [plain_suite(), number_suite()]),
      ])
      |> set_max_concurrency(1)
      |> add_before_each_test(fn(info) { send_name(names, info) })
      |> silent()
      |> run()

      // Act
      let actual_value = receive_all(names, [])

      // Assert
      actual_value
      |> should
      |> match_equal([["all", "plain", "passes"], ["all", "number", "gets 41"]])
      |> require_match("the hook should see the group name")
    }),

    it("join keeps the groups of each test in one suite", fn() {
      // Arrange
      let suite_names = new_subject()
      let joined =
        join(name: "checkout", suites: [plain_suite(), number_suite()])
      let results =
        new([joined])
        |> add_before_each_suite(fn(info) { send_suite_name(suite_names, info) })
        |> silent()
        |> run()
        |> get_tests
        |> map(full_name_and_status)

      // Act
      let actual_value = #(
        suite.name(joined),
        results,
        receive_all(suite_names, []),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(
        #(
          "checkout",
          [#(["plain", "passes"], Passed), #(["number", "gets 41"], Passed)],
          [["checkout"]],
        ),
      )
      |> require_match("join should make one suite with the same tests")
    }),

    it("set_source gives each test the source", fn() {
      // Act
      let actual_value =
        group(name: "all", suites: [plain_suite(), number_suite()])
        |> set_source(source: "module_test")
        |> suite.tests
        |> map(source)

      // Assert
      actual_value
      |> should
      |> match_equal([Some("module_test"), Some("module_test")])
      |> require_match("each test should have the source")
    }),

    it("set_source keeps a source that a test already has", fn() {
      // Arrange
      let sourced =
        set_source(suite: feature_file_suite(), source: "module_test")
      let ran =
        new([sourced])
        |> set_test_filter(has_source(_, "cart.feature"))
        |> silent()
        |> run()
        |> get_tests
        |> map(full_name_and_status)

      // Act
      let actual_value = #(map(suite.tests(sourced), source), ran)

      // Assert
      actual_value
      |> should
      |> match_equal(
        #([Some("cart.feature"), Some("module_test")], [
          #(["cart", "from the file"], Passed),
        ]),
      )
      |> require_match("only a test with no source should get the new source")
    }),

    it("set_source keeps the source of an earlier set_source", fn() {
      // Act
      let actual_value =
        plain_suite()
        |> set_source(source: "custom")
        |> set_source(source: "module_test")
        |> suite.tests
        |> map(source)

      // Assert
      actual_value
      |> should
      |> match_equal([Some("custom")])
      |> require_match("the first source should stay")
    }),

    it("a filter that keeps no test of a tree does not run the tree", fn() {
      // Arrange
      let events = new_subject()
      let results =
        new([
          group(name: "all", suites: [
            hooked_suite("first", events),
            hooked_suite("second", events),
          ]),
        ])
        |> set_test_filter(is_named(_, "second test"))
        |> silent()
        |> run()
        |> get_tests
        |> map(full_name_and_status)

      // Act
      let actual_value = #(results, receive_all(events, []))

      // Assert
      actual_value
      |> should
      |> match_equal(
        #([#(["all", "second", "second test"], Passed)], [["second"]]),
      )
      |> require_match("only the tree with a kept test should run")
    }),

    it("run runs each tree of the suite", fn() {
      // Act
      let actual_value =
        run_with_progress(
          group(name: "all", suites: [plain_suite(), number_suite()]),
          "2/2",
        )

      // Assert
      actual_value
      |> should
      |> match_equal(#(
        [
          #(["all", "plain", "passes"], Passed),
          #(["all", "number", "gets 41"], Passed),
        ],
        True,
      ))
      |> require_match("the progress bar should reach 2/2 with both results")
    }),
  ])
}

fn plain_suite() {
  describe("plain", [
    it("passes", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

fn number_suite() {
  build_from_tree(
    tree("number", 41, [unit_context.it("gets 41", check_number)]),
  )
}

fn check_number(number: Int) {
  // Act
  let actual_value = number

  // Assert
  actual_value
  |> should
  |> match_equal(41)
  |> require_match("the test should get 41")
}

/// A suite whose `before_all` hook sends its name to `events`.
fn hooked_suite(name: String, events: Subject(List(String))) {
  describe(name, [
    before_all(fn() { send_list(events, [name]) }),
    it(name <> " test", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

fn send_list(events: Subject(List(String)), names: List(String)) {
  send(events, names)
  Ok(Nil)
}

fn is_named(info: TestInfo, name: String) -> Bool {
  info.name == name
}

fn run_all(suites: List(TestSuite)) -> List(#(List(String), Status)) {
  new(suites)
  |> silent()
  |> run()
  |> get_tests
  |> map(full_name_and_status)
}

fn full_name(info: TestInfo) -> List(String) {
  get_full_name(info.groups, info.name)
}

fn source(info: TestInfo) -> Option(String) {
  info.source
}

fn full_name_and_status(result: TestResult) -> #(List(String), Status) {
  #(get_full_name(result.groups, result.name), result.status)
}

fn send_name(names: Subject(List(String)), info: TestInfo) {
  send_list(names, full_name(info))
}

fn send_suite_name(names: Subject(List(String)), info: SuiteInfo) {
  send_list(names, [info.name])
}

fn receive_all(
  subject: Subject(List(String)),
  received_rev: List(List(String)),
) -> List(List(String)) {
  case receive(subject, 0) {
    Ok(item) -> receive_all(subject, [item, ..received_rev])
    Error(Nil) -> reverse(received_rev)
  }
}

/// A suite with one test that has the source `cart.feature` and one test
/// with no source.
fn feature_file_suite() -> TestSuite {
  build_from_tree(
    tree(name: "cart", initial: Nil, tests: [
      Test(
        name: "from the file",
        tags: [],
        kind: Unit,
        run: NoInput(fn() { Ok(AssertionOk) }),
        timeout_ms: None,
        source: Some("cart.feature"),
      ),
      Test(
        name: "with no file",
        tags: [],
        kind: Unit,
        run: NoInput(fn() { Ok(AssertionOk) }),
        timeout_ms: None,
        source: None,
      ),
    ]),
  )
}

fn has_source(info: TestInfo, path: String) -> Bool {
  info.source == Some(path)
}
