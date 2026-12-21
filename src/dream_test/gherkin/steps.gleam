//// Step definition registry for Gherkin scenarios.
////
//// Use this module to:
////
//// - Build a `StepRegistry(state)` with the state type of your feature, its
////   initial value, and one step definition for each pattern.
//// - Match step text against registered patterns (including typed placeholders).
//// - Extract typed captures (`{int}`, `{float}`, `{string}`, `{word}`, `{}`).
////
//// ## Scenario state
////
//// Each feature has one state type that you choose, for example a record with
//// a cart and a checkout result. `new(initial:)` gets its initial value. Each
//// scenario starts from the initial value in its own process. The steps of the
//// scenario then pass the value from one step to the next:
////
//// - A `given` or `when` step is an action. It gets the state and returns the
////   new state, or an error.
//// - A `then` step is a check. It gets the state and returns an assertion
////   result. It cannot change the state.
////
//// The state is an immutable value, so two scenarios cannot share it, and
//// nothing needs cleanup after a scenario.
////
//// ## When a step fails
////
//// A scenario stops at its first step that fails: a check that fails, an
//// `Error` from a step function, an undefined step, or a crash in a step
//// function (the operator `crash`). The failure has the payload
//// `types.StepFailure`, which names the step, its `.feature` file and its
//// line when the parser read them, and holds the payload of the failure
//// inside the step as `cause`. The reporters print the step on a `Step:`
//// line.
////
//// ## Example
////
//// ### Register cart steps <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/steps/module.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/gherkin/steps.{
////   type StepContext, type StepRegistry, format_step_error, get_int, given, new,
////   then, when,
//// }
//// import dream_test/matchers.{match_equal, require_match, should}
//// import dream_test/types.{type AssertionResult}
//// import gleam/result.{map_error, try}
////
//// pub fn cart_steps() -> StepRegistry(Int) {
////   new(initial: 0)
////   |> given("I have {int} items in my cart", step_have_items)
////   |> when("I add {int} more items", step_add_items)
////   |> then("I should have {int} items total", step_should_have)
//// }
////
//// fn step_have_items(_count: Int, context: StepContext) -> Result(Int, String) {
////   get_int(context.captures, 0) |> map_error(format_step_error)
//// }
////
//// fn step_add_items(count: Int, context: StepContext) -> Result(Int, String) {
////   use added <- try(get_int(context.captures, 0) |> map_error(format_step_error))
////   Ok(count + added)
//// }
////
//// fn step_should_have(
////   count: Int,
////   context: StepContext,
//// ) -> Result(AssertionResult, String) {
////   use expected <- try(
////     get_int(context.captures, 0) |> map_error(format_step_error),
////   )
////   count
////   |> should
////   |> match_equal(expected)
////   |> require_match("Cart count mismatch")
//// }
//// ```
////
//// ## Phases
////
//// Every step definition belongs to exactly one phase: `given` (Arrange),
//// `when` (Act) or `then` (Assert). A step matches only the definitions of
//// its phase. `And`, `But` and `*` steps take the phase of the step before
//// them. The phase sets what a definition can do: a `given` or `when`
//// definition is an action that changes the state, and a `then` definition
//// is a check that cannot change it.
////
//// Each pattern can have one definition for each phase. A second definition
//// of the same pattern in the same phase is an error: `find_step` and
//// `validate` return it, and every scenario that uses the registry fails with
//// it.
////
//// ## Placeholder types
////
//// Step patterns use typed placeholders:
////
//// - `{int}`: integers (e.g. `42`, `-5`)
//// - `{float}`: numbers as Cucumber reads them (e.g. `3.14`, `-0.5`, `20`, `1e5`)
//// - `{string}`: double-quoted strings (e.g. `"hello world"`)
//// - `{word}`: a run of characters with no space (e.g. `alice`, `user42`)
//// - `{}`: any text in one word
////
//// Placeholders can include literal prefixes/suffixes. For example, `${float}`
//// matches `$19.99` but captures `19.99` as a `Float`.
////
//// Step text and patterns are split into words in the same way: at spaces,
//// with a double-quoted run kept in one word. So a pattern without
//// placeholders always matches its own text. When more than one pattern
//// matches, a literal word wins over a placeholder. The Gherkin step
//// matching section of the reference guide has the full priority rules.
////
//// ## Capture errors
////
//// The capture helpers return a `Result`. At a step boundary use `result.map_error(format_step_error)` and
//// `result.try`, so the scenario fails with a message that names the capture,
//// for example `Capture 0 is the word "apples", not an integer`. Do not hide
//// the error with `result.unwrap`: the scenario then runs with a wrong value.

import dream_test/gherkin/step_trie.{
  type CapturedValue, type DefinitionError, type StepMatch, type StepTrie,
  CapturedFloat, CapturedInt, CapturedString, CapturedWord, StepMatch,
  format_definition_error, insert, lookup,
}
import dream_test/gherkin/types.{
  type Background, type DataTable, type DocString, type Examples,
  type ExamplesTable, type Rule, type Scenario, type Step, type StepPhase,
  DataTable, DocString, Examples, GivenPhase, MissingPhase, Step, ThenPhase,
  WhenPhase, find_phase, keyword_to_string, phase_to_string,
}
import dream_test/sandbox.{format_sandbox_error, run_catching}
import dream_test/suite.{type TestSuite}
import dream_test/types.{
  type AssertionResult, type SuiteContext, AssertionFailed, AssertionFailure,
  AssertionOk, ContextFromSetup, FixedContext, GherkinScenario, StepFailure,
  Test, WithInput,
} as dream_types
import gleam/float
import gleam/int
import gleam/list.{append, flatten, length, map, reverse, zip}
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/string.{inspect, join, replace, trim_end}

// ============================================================================
// Types
// ============================================================================

/// The data of the step that runs, apart from the scenario state.
///
/// - `captures` - Values captured from pattern placeholders
/// - `table` - Optional DataTable argument from the step
/// - `doc_string` - Optional DocString argument from the step
/// - `scenario_id` - The id of the scenario, unique in the run
///
/// ## Example
///
/// ### Read the scenario id in a step <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/steps/step_context.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/steps.{type StepContext}
///
/// pub type Order {
///   Order(name: String)
/// }
///
/// pub fn step_order_name(
///   _order: Order,
///   context: StepContext,
/// ) -> Result(Order, String) {
///   Ok(Order(name: context.scenario_id))
/// }
/// ```
///
pub type StepContext {
  /// Pass the captures and any attached data to a step handler.
  StepContext(
    /// Values captured from pattern placeholders, in order
    captures: List(CapturedValue),
    /// Optional DataTable attached to the step
    table: Option(List(List(String))),
    /// Optional DocString attached to the step
    doc_string: Option(String),
    /// The scenario id: the Feature name, the Rule group (if any) and the
    /// scenario name, joined with `::`, then `#` and a number, for
    /// example `"Shopping Cart::Adding items#12"`. The id is unique in the
    /// run, also for two scenarios with the same name. Use it to make names
    /// (for example database rows or files) that no other scenario uses.
    /// The number after `#` changes between runs, so do not use the id to
    /// key data that you keep between runs.
    scenario_id: String,
  )
}

/// A step definition that `find_step` found.
///
/// The phase of the definition sets its kind:
///
/// - `Action(run)`: a `given` or `when` definition. `run` gets the state and
///   the step context, and returns the new state. An `Error(message)` fails
///   the scenario with `message`, and the steps after it do not run.
/// - `Check(run)`: a `then` definition. `run` gets the state and the step
///   context, and returns an assertion result, like a unit test body. A
///   failed assertion or an `Error(message)` fails the scenario, and the
///   steps after it do not run. The next step gets the same state.
///
/// You do not make a `StepDefinition`: `given`, `when` and `then` take your
/// function directly.
///
/// ## Example
///
/// ### Check the kind of a found definition <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/steps/step_definition.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/steps.{
///   type StepContext, Action, Check, find_step, format_step_error, get_int, new,
///   then,
/// }
/// import dream_test/gherkin/types.{ThenPhase}
/// import dream_test/matchers.{
///   build_failure, match_equal, require_match, should, succeed,
/// }
/// import dream_test/types.{type AssertionResult} as _
/// import gleam/result.{map_error, try}
///
/// pub fn then_definition_is_a_check() -> Result(AssertionResult, String) {
///   let registry =
///     new(initial: 0)
///     |> then("I should have {int} items", step_should_have)
///
///   use matched <- try(
///     find_step(registry, ThenPhase, "I should have 3 items")
///     |> map_error(format_step_error),
///   )
///
///   case matched.handler {
///     Action(_) -> Ok(build_failure("a Then definition is never an action"))
///     Check(_) -> Ok(succeed())
///   }
/// }
///
/// fn step_should_have(
///   count: Int,
///   context: StepContext,
/// ) -> Result(AssertionResult, String) {
///   use expected <- try(
///     get_int(context.captures, 0) |> map_error(format_step_error),
///   )
///   count
///   |> should
///   |> match_equal(expected)
///   |> require_match("Cart count mismatch")
/// }
/// ```
///
pub type StepDefinition(state) {
  /// A `given` or `when` definition. It changes the state.
  Action(run: StepAction(state))
  /// A `then` definition. It makes sure the state is correct.
  Check(run: StepCheck(state))
}

/// The function of a `given` or `when` step: it gets the state and the step
/// context, and returns the new state or an error message.
type StepAction(state) =
  fn(state, StepContext) -> Result(state, String)

/// The function of a `then` step: it gets the state and the step context,
/// and returns an assertion result or an error message.
type StepCheck(state) =
  fn(state, StepContext) -> Result(AssertionResult, String)

/// Step registry backed by radix trie.
///
/// Stores where each scenario gets its starting state and the step
/// definitions, and provides fast lookup.
///
/// “Fast” here means lookup cost grows with the **length of the step text**,
/// not with how many step definitions you’ve registered.
///
pub opaque type StepRegistry(state) {
  StepRegistry(
    /// Where each scenario gets its starting state: a fixed value
    /// (`new`) or a setup (`new_with_setup`), never both.
    start: SuiteContext(state),
    /// The `given` and `when` definitions.
    actions: StepTrie(StepAction(state)),
    /// The `then` definitions.
    checks: StepTrie(StepCheck(state)),
    /// Duplicate step definition errors, newest first.
    errors_newest_first: List(DefinitionError),
  )
}

/// One test of the suite of `to_suite`.
///
/// `Group` and `Feature` have the same names as `dream_test/types.Group`
/// and `dream_test/gherkin/types.Feature`. When a module imports two of
/// these names unqualified, the compiler reports the clash as an error.
/// Then write the test qualified, for example `steps.Feature(cart)` or
/// `steps.Group(...)`.
///
/// - `Feature(feature)`: a group named after the Feature, with its tags and
///   a test for each scenario, as in `build_feature_suite`. The scenarios
///   run with the steps of the registry of `to_suite`. A Feature gets its
///   tests only here, so it cannot run with the steps of one registry and
///   the start of another.
/// - `Scenarios(feature)`: the tests of the scenarios of a Feature, and a
///   group for each Rule, with no group for the Feature. The tags of the
///   Feature itself are not on these tests.
/// - `Group(name, tags, tests)`: a group of your own, for example with a
///   tag, that holds more tests.
/// - `Node(node)`: a test, a hook or a group that you make, for example
///   with `unit_context.it` or `unit_context.before_each`. It gets the same
///   start as the scenarios.
pub type SuiteTest(state) {
  /// Run the scenarios of one feature under its feature name.
  Feature(feature: types.Feature)
  /// Include the scenarios directly in the surrounding suite.
  Scenarios(feature: types.Feature)
  /// Organize nested tests under a common name and tags.
  Group(name: String, tags: List(String), tests: List(SuiteTest(state)))
  /// Embed an existing Dream Test node in this suite.
  Node(node: dream_types.Node(state))
}

/// What the scenarios of a Feature or a Rule share.
type ScenarioScope(state) {
  ScenarioScope(
    feature_name: String,
    /// The name of the Feature when the scenarios are in the group of the
    /// Feature, or `None` for the scenarios of `Scenarios`.
    feature_group: Option(String),
    source: Option(String),
    registry: StepRegistry(state),
    /// The name of the Rule group (`Rule: <name>`) for the scenarios of a
    /// Rule, or `None` for the scenarios outside a Rule.
    rule_group: Option(String),
    background_steps: List(Step),
  )
}

/// The options of `erlang:unique_integer/1`. Gleam gives them to Erlang as
/// the atoms `positive` and `monotonic`.
type UniqueIntegerOption {
  Positive
  Monotonic
}

/// One test to build: its name, its own tags and its steps.
type ScenarioRun {
  ScenarioRun(name: String, tags: List(String), steps: List(Step))
}

/// The rows of one Examples table, with the scenario they expand.
type ExampleRows {
  ExampleRows(scenario: Scenario, section: Examples, headers: List(String))
}

/// The data that stays the same for every step of one scenario. `source`
/// is the path of the `.feature` file, when the scenario came from one.
type ScenarioExecution(state) {
  ScenarioExecution(
    scenario_id: String,
    source: Option(String),
    registry: StepRegistry(state),
  )
}

/// The result of one step: run the next step with this state, or stop the
/// scenario with this result.
type StepOutcome(state) {
  Continue(state: state)
  Stop(result: AssertionResult)
}

/// A step definition with the context and the state to call it with.
type DefinitionCall(state) {
  DefinitionCall(
    definition: StepDefinition(state),
    context: StepContext,
    state: state,
  )
}

/// A problem registering, finding or reading a step.
pub type StepError {
  /// All conflicting definitions in registration order.
  InvalidDefinitions(errors: List(DefinitionError))
  /// No pattern in this phase matched the input.
  UndefinedStep(phase: StepPhase, text: String)
  /// The step did not supply the requested capture.
  MissingCapture(index: Int, count: Int)
  /// The capture exists but has a different type.
  WrongCapture(index: Int, actual: CapturedValue, expected: String)
}

// ============================================================================
// Registry Construction
// ============================================================================

/// Create an empty step registry with the initial scenario state.
///
/// Each scenario that runs with this registry starts from `initial`. Chain
/// `given`, `when` and `then` calls to add steps.
///
/// ## Example
///
/// ### Make a registry with two steps <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/steps/new.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/steps.{
///   type StepContext, type StepRegistry, format_step_error, get_int, given, new,
///   then,
/// }
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult}
/// import gleam/result.{map_error, try}
///
/// pub fn item_steps() -> StepRegistry(Int) {
///   new(initial: 0)
///   |> given("I have {int} items", step_have_items)
///   |> then("I should have {int} items", step_should_have)
/// }
///
/// fn step_have_items(_count: Int, context: StepContext) -> Result(Int, String) {
///   get_int(context.captures, 0) |> map_error(format_step_error)
/// }
///
/// fn step_should_have(
///   count: Int,
///   context: StepContext,
/// ) -> Result(AssertionResult, String) {
///   use expected <- try(
///     get_int(context.captures, 0) |> map_error(format_step_error),
///   )
///   count
///   |> should
///   |> match_equal(expected)
///   |> require_match("Cart count mismatch")
/// }
/// ```
///
pub fn new(initial initial: state) -> StepRegistry(state) {
  StepRegistry(
    start: FixedContext(initial),
    actions: step_trie.new(),
    checks: step_trie.new(),
    errors_newest_first: [],
  )
}

/// Create an empty step registry whose scenarios start from the value of
/// a setup.
///
/// `setup` runs once for each tree that the registry builds, that is for
/// each suite that `build_feature_suite`, `to_suite` or
/// `gherkin/discover.load_feature_suite` makes from it. It runs before the first
/// scenario of that tree, and only when at least one of its scenarios
/// runs. `gherkin/discover.load_feature_suite` makes one tree for the scenarios of
/// all the files, so the setup runs once for all of them. Each scenario starts from its value, so a change that one
/// scenario makes to its state does not reach the next one. `teardown`
/// gets the same value after the last scenario.
///
/// The setup and the teardown run in one process that lives while the
/// scenarios run, so a server that the setup starts and links stays
/// alive. When `setup` returns `Error`, crashes or times out, each
/// scenario is `SetupFailed` with the operator `context setup` and `teardown`
/// does not run. See `context.setup` for the other
/// cases.
///
/// ## Example
///
/// ### Start each scenario from a setup <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/steps/new_with_setup.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/steps.{
///   type StepContext, type StepRegistry, create_with_setup, format_step_error,
///   get_string, given, then, when,
/// }
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult}
/// import gleam/result.{map_error, try}
///
/// pub type PingState {
///   PingState(running: Bool, reply: String)
/// }
///
/// pub fn server_steps() -> StepRegistry(PingState) {
///   create_with_setup(setup: start_server, teardown: stop_server)
///   |> given("the server is running", step_server_running)
///   |> when("I ping the server", step_ping)
///   |> then("the reply is {string}", step_reply_is)
/// }
///
/// fn start_server() -> Result(PingState, String) {
///   Ok(PingState(running: True, reply: ""))
/// }
///
/// fn stop_server(_server: PingState) -> Result(Nil, String) {
///   Ok(Nil)
/// }
///
/// fn step_server_running(
///   state: PingState,
///   _context: StepContext,
/// ) -> Result(PingState, String) {
///   case state.running {
///     True -> Ok(state)
///     False -> Error("the server is not running")
///   }
/// }
///
/// fn step_ping(
///   state: PingState,
///   _context: StepContext,
/// ) -> Result(PingState, String) {
///   Ok(PingState(..state, reply: "pong"))
/// }
///
/// fn step_reply_is(
///   state: PingState,
///   context: StepContext,
/// ) -> Result(AssertionResult, String) {
///   use expected <- try(
///     get_string(context.captures, 0) |> map_error(format_step_error),
///   )
///   state.reply
///   |> should
///   |> match_equal(expected)
///   |> require_match("unexpected reply")
/// }
/// ```
///
pub fn create_with_setup(
  setup setup: fn() -> Result(state, String),
  teardown teardown: fn(state) -> Result(Nil, String),
) -> StepRegistry(state) {
  StepRegistry(
    start: ContextFromSetup(setup: setup, teardown: teardown),
    actions: step_trie.new(),
    checks: step_trie.new(),
    errors_newest_first: [],
  )
}

/// Make a suite whose tests start as the registry says: from the state of
/// `new`, or from the value of the setup of `create_with_setup`. The setup
/// runs one time for all the tests, and only when at least one of
/// their tests runs.
///
/// `gherkin/discover.load_feature_suite` uses it. Use it
/// to run several Features with one start, for example one server for all
/// of them. The scenarios of every `Feature` and `Scenarios` test run with
/// the steps of `registry`.
///
/// ## Parameters
///
/// - `registry`: the steps, and where each test starts
/// - `name`: the name of the top-level group
/// - `tags`: the tags of the top-level group
/// - `tests`: the Features, groups, tests and hooks (see `SuiteTest`)
///
/// ## Example
///
/// ### Combine features, groups and unit tests <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/steps/to_suite.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/steps.{
///   type StepRegistry, Feature, Group, Node, build_suite,
/// }
/// import dream_test/gherkin/types as gherkin_types
/// import dream_test/matchers.{succeed}
/// import dream_test/suite.{type TestSuite}
/// import dream_test/types.{type AssertionResult}
/// import dream_test/unit_context.{it}
///
/// pub fn shop_suite(
///   steps steps: StepRegistry(Int),
///   cart cart: gherkin_types.Feature,
///   invoice invoice: gherkin_types.Feature,
/// ) -> TestSuite {
///   build_suite(registry: steps, name: "Shop", tags: [], tests: [
///     Feature(cart),
///     Group(name: "Billing", tags: ["billing"], tests: [
///       Feature(invoice),
///     ]),
///     Node(it("the server answers", answers)),
///   ])
/// }
///
/// fn answers(_count: Int) -> Result(AssertionResult, String) {
///   // Act
///   let outcome = succeed()
///
///   // Assert
///   Ok(outcome)
/// }
/// ```
///
pub fn build_suite(
  registry registry: StepRegistry(state),
  name name: String,
  tags tags: List(String),
  tests tests: List(SuiteTest(state)),
) -> TestSuite {
  suite.new(
    name: name,
    tags: tags,
    tests: tests_to_nodes(tests, registry),
    context: registry.start,
  )
}

/// Make a suite from one parsed Feature.
///
/// The top-level group of the suite is the Feature. So the BDD and Gherkin
/// reporters print `Feature: <name>` for it, and each scenario has
/// `feature: Some(<name>)`. The suite has one test for each scenario, and one
/// test for each example row of a scenario with `Examples`. Each Rule becomes
/// a group named `Rule: <name>` (or `Rule:` when the Rule has no name). So the
/// full name of a scenario in a Rule is `Feature > Rule: <name> > Scenario`.
///
/// The steps of the Feature Background run first, then the steps of the Rule
/// Background, then the scenario steps. So a scenario that starts with `And`,
/// `But` or `*` takes the phase of the last Background step.
///
/// An example row test is named `<scenario> (Example N)`, or
/// `<scenario> (<examples name>, Example N)` when its `Examples` section has
/// a name. N counts the rows of all `Examples` sections of the scenario, from
/// 1.
///
/// Tags follow Gherkin: a scenario inherits the Feature tags and the Rule
/// tags. The top-level group holds the Feature tags, a Rule group holds the
/// Rule tags, and a test holds the scenario tags, then the `Examples` tags.
/// The runner adds the tags of the groups of a test in front of its own tags.
/// So the tags of a test result, and the tags that a `runner.set_test_filter`
/// predicate sees, are the Feature tags, then the Rule tags, then the
/// scenario tags, then the `Examples` tags, each one time.
///
/// Use `to_suite` to put several Features, groups and tests under one name
/// with one start. Use `gherkin/discover.load_feature_suite` to load `.feature` files
/// by a pattern.
///
/// ## Parameters
///
/// - `registry`: the steps, and where each scenario starts
/// - `feature`: the parsed Feature, for example from `parser.parse_file`
///
/// ## Returns
///
/// A `TestSuite` to run with `runner.new([suite]) |> runner.run()`.
///
/// ## Example
///
/// ### Run a parsed feature file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/steps/feature_suite.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/parser.{parse_file}
/// import dream_test/gherkin/steps.{
///   type StepContext, build_feature_suite, format_step_error, get_int, given, new,
///   then, when,
/// }
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/suite.{type TestSuite}
/// import dream_test/types.{type AssertionResult}
/// import gleam/result.{map_error, try}
///
/// pub fn cart_feature_suite() -> TestSuite {
///   let assert Ok(feature) = parse_file("test/features/shopping_cart.feature")
///
///   let registry =
///     new(initial: 0)
///     |> given("I have {int} items in my cart", step_have_items)
///     |> when("I add {int} more items", step_add_items)
///     |> then("I should have {int} items total", step_should_have)
///
///   build_feature_suite(registry: registry, feature: feature)
/// }
///
/// fn step_have_items(_count: Int, context: StepContext) -> Result(Int, String) {
///   get_int(context.captures, 0) |> map_error(format_step_error)
/// }
///
/// fn step_add_items(count: Int, context: StepContext) -> Result(Int, String) {
///   use added <- try(get_int(context.captures, 0) |> map_error(format_step_error))
///   Ok(count + added)
/// }
///
/// fn step_should_have(
///   count: Int,
///   context: StepContext,
/// ) -> Result(AssertionResult, String) {
///   use expected <- try(
///     get_int(context.captures, 0) |> map_error(format_step_error),
///   )
///   count
///   |> should
///   |> match_equal(expected)
///   |> require_match("Cart count mismatch")
/// }
/// ```
///
pub fn build_feature_suite(
  registry registry: StepRegistry(state),
  feature feature: types.Feature,
) -> TestSuite {
  suite.new(
    name: feature.name,
    tags: feature.tags,
    tests: get_feature_tests(feature, registry, Some(feature.name)),
    context: registry.start,
  )
}

/// Register a Given step definition.
///
/// Given steps arrange the initial context. A Given step is an action: it
/// gets the state and returns the new state.
///
/// ## Parameters
///
/// - `registry`: The registry to add to
/// - `pattern`: Step pattern with placeholders
/// - `action`: Gets the state and the step context, and returns the new
///   state, or an error message that fails the scenario
///
/// ## Returns
///
/// A new registry containing the added step.
///
/// ## Example
///
/// ### Register a Given step <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/steps/given.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/steps.{
///   type StepContext, type StepRegistry, format_step_error, get_int, given, new,
/// }
/// import gleam/result.{map_error}
///
/// pub fn count_steps() -> StepRegistry(Int) {
///   new(initial: 0) |> given("I have {int} items", step_count)
/// }
///
/// fn step_count(_count: Int, context: StepContext) -> Result(Int, String) {
///   get_int(context.captures, 0) |> map_error(format_step_error)
/// }
/// ```
///
pub fn given(
  registry registry: StepRegistry(state),
  pattern pattern: String,
  action action: fn(state, StepContext) -> Result(state, String),
) -> StepRegistry(state) {
  add_action(registry, GivenPhase, pattern, action)
}

/// Register a When step definition.
///
/// When steps do the action or event under test. A When step is an action:
/// it gets the state and returns the new state.
///
/// ## Parameters
///
/// - `registry`: The registry to add to
/// - `pattern`: Step pattern with placeholders
/// - `action`: Gets the state and the step context, and returns the new
///   state, or an error message that fails the scenario
///
/// ## Returns
///
/// A new registry containing the added step.
///
/// ## Example
///
/// ### Register a When step <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/steps/when.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/steps.{
///   type StepContext, type StepRegistry, format_step_error, get_int, new, when,
/// }
/// import gleam/result.{map_error, try}
///
/// pub fn add_steps() -> StepRegistry(Int) {
///   new(initial: 0) |> when("I add {int} items", step_add)
/// }
///
/// fn step_add(count: Int, context: StepContext) -> Result(Int, String) {
///   use added <- try(get_int(context.captures, 0) |> map_error(format_step_error))
///   Ok(count + added)
/// }
/// ```
///
pub fn when(
  registry registry: StepRegistry(state),
  pattern pattern: String,
  action action: fn(state, StepContext) -> Result(state, String),
) -> StepRegistry(state) {
  add_action(registry, WhenPhase, pattern, action)
}

/// Register a Then step definition.
///
/// Then steps assert the expected outcome. A Then step is a check: it gets
/// the state and returns an assertion result. It cannot change the state,
/// so the next step gets the same state.
///
/// ## Parameters
///
/// - `registry`: The registry to add to
/// - `pattern`: Step pattern with placeholders
/// - `check`: Gets the state and the step context, and returns an assertion
///   result, or an error message that fails the scenario
///
/// ## Returns
///
/// A new registry containing the added step.
///
/// ## Example
///
/// ### Register a Then step <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/steps/then.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/steps.{
///   type StepContext, type StepRegistry, format_step_error, get_int, new, then,
/// }
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult}
/// import gleam/result.{map_error, try}
///
/// pub fn count_check_steps() -> StepRegistry(Int) {
///   new(initial: 0)
///   |> then("I should have {int} items", step_should_have)
/// }
///
/// fn step_should_have(
///   count: Int,
///   context: StepContext,
/// ) -> Result(AssertionResult, String) {
///   use expected <- try(
///     get_int(context.captures, 0) |> map_error(format_step_error),
///   )
///   count
///   |> should
///   |> match_equal(expected)
///   |> require_match("Cart count mismatch")
/// }
/// ```
///
pub fn then(
  registry registry: StepRegistry(state),
  pattern pattern: String,
  check check: fn(state, StepContext) -> Result(AssertionResult, String),
) -> StepRegistry(state) {
  case insert(registry.checks, ThenPhase, pattern, check) {
    Ok(updated) -> StepRegistry(..registry, checks: updated)
    Error(message) -> add_error(registry, message)
  }
}

/// Check a registry for duplicate step definitions.
///
/// Registering the same pattern twice in one phase (for example two `given`
/// calls with `"I have {int} items"`) is an error. The builder functions keep
/// the first definition and record the error. `validate` returns the
/// recorded errors, one per line. Every scenario that runs with a registry
/// that has errors fails with this message, so a duplicate cannot be missed.
///
/// The same pattern in different phases (for example `given` and `then`) is
/// not a duplicate.
///
/// ## Returns
///
/// - `Ok(Nil)`: The registry has no duplicate step definitions
/// - `Error(InvalidDefinitions(errors))` with every duplicate step definition
///
/// ## Example
///
/// ### Find a duplicate step definition <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/steps/validate.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/steps.{
///   type StepContext, format_step_error, get_int, given, new, validate,
/// }
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult}
/// import gleam/result.{map_error}
///
/// pub fn duplicate_pattern_is_an_error() -> Result(AssertionResult, String) {
///   new(initial: 0)
///   |> given("I have {int} items", step_count)
///   |> given("I have {int} items", step_count)
///   |> validate
///   |> map_error(format_step_error)
///   |> should
///   |> match_equal(Error(
///     "Duplicate step definition: Given \"I have {int} items\" is already defined. Each pattern can have one definition for each of Given, When and Then.",
///   ))
///   |> require_match("expected a duplicate step definition error")
/// }
///
/// fn step_count(_count: Int, context: StepContext) -> Result(Int, String) {
///   get_int(context.captures, 0) |> map_error(format_step_error)
/// }
/// ```
///
pub fn validate(
  registry registry: StepRegistry(state),
) -> Result(Nil, StepError) {
  case registry.errors_newest_first {
    [] -> Ok(Nil)
    errors -> Error(InvalidDefinitions(reverse(errors)))
  }
}

// ============================================================================
// Step Lookup
// ============================================================================

/// Find a matching step definition.
///
/// Searches the registry for a definition of the given phase that matches
/// the text. Returns the definition (as `handler`) and captured values on
/// success, or an error
/// message. A registry with duplicate step definitions gives the error of
/// `validate`.
///
/// ## Performance
///
/// Lookup follows the words of the step text through a trie, so its cost
/// depends on the number of words in the step text, not on the number of
/// registered steps. When a branch of the trie does not match, lookup goes
/// back and tries the next branch. Each branch that it tries adds to the
/// cost.
///
/// Words are separated by spaces. A double-quoted string is one word:
/// - `"I add 2 items"` → 4 words (`["I", "add", "2", "items"]`)
/// - `"the message is \"hello world\""` → 4 words (`["the", "message", "is", "\"hello world\""]`)
///
/// ## Parameters
///
/// - `registry`: The registry to search
/// - `phase`: The phase of the step (`GivenPhase`, `WhenPhase` or
///   `ThenPhase`). Resolve `And`, `But` and `*` steps with
///   `types.find_phase` first.
/// - `text`: Step text to match
///
/// ## Returns
///
/// - `Ok(StepMatch)`: Contains the matched definition and captured values
/// - `Error(step_error)` for an undefined step or invalid definitions
///
/// ## Example
///
/// ### Find the definition for a step <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/steps/find_step.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/steps.{
///   type StepContext, count_captures, find_step, format_step_error, get_int, given,
///   new,
/// }
/// import dream_test/gherkin/types.{GivenPhase}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
/// import gleam/result.{map_error, try}
///
/// pub fn item_count_step_has_one_capture() -> Result(AssertionResult, String) {
///   let registry = new(initial: 0) |> given("I have {int} items", step_count)
///
///   use matched <- try(
///     find_step(registry, GivenPhase, "I have 3 items")
///     |> map_error(format_step_error),
///   )
///
///   count_captures(matched.captures)
///   |> should
///   |> match_equal(1)
///   |> require_match("expected exactly one capture")
/// }
///
/// fn step_count(_count: Int, context: StepContext) -> Result(Int, String) {
///   get_int(context.captures, 0) |> map_error(format_step_error)
/// }
/// ```
///
pub fn find_step(
  registry registry: StepRegistry(state),
  phase phase: StepPhase,
  text text: String,
) -> Result(StepMatch(StepDefinition(state)), StepError) {
  case validate(registry) {
    Ok(Nil) -> find_registered_step(registry, phase, text)
    Error(message) -> Error(message)
  }
}

// ============================================================================
// Capture Extraction Helpers
// ============================================================================

/// Get an Int capture by index (0-based).
///
/// Returns the captured integer value at the given index, or an error
/// if the index is out of bounds or the value isn't an integer.
///
/// ## Parameters
///
/// - `captures`: List of captured values from StepContext
/// - `index`: 0-based index of the capture to retrieve
///
/// ## Example
///
/// ### Read an integer capture <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/steps/get_int.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/steps.{type StepContext, format_step_error, get_int}
/// import gleam/result.{map_error}
///
/// pub fn step_int(_value: Int, context: StepContext) -> Result(Int, String) {
///   get_int(context.captures, 0) |> map_error(format_step_error)
/// }
/// ```
///
pub fn get_int(
  captures captures: List(CapturedValue),
  index index: Int,
) -> Result(Int, StepError) {
  case get_at_index(captures, index) {
    Some(CapturedInt(value)) -> Ok(value)
    Some(other) -> Error(WrongCapture(index, other, "an integer"))
    None -> Error(MissingCapture(index, length(captures)))
  }
}

/// Get a Float capture by index (0-based).
///
/// Returns the captured float value at the given index, or an error
/// if the index is out of bounds or the value isn't a float.
///
/// ## Parameters
///
/// - `captures`: List of captured values from StepContext
/// - `index`: 0-based index of the capture to retrieve
///
/// ## Example
///
/// ### Read a float capture <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/steps/get_float.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/steps.{type StepContext, format_step_error, get_float}
/// import gleam/result.{map_error}
///
/// pub fn step_float(
///   _value: Float,
///   context: StepContext,
/// ) -> Result(Float, String) {
///   get_float(context.captures, 0) |> map_error(format_step_error)
/// }
/// ```
///
pub fn get_float(
  captures captures: List(CapturedValue),
  index index: Int,
) -> Result(Float, StepError) {
  case get_at_index(captures, index) {
    Some(CapturedFloat(value)) -> Ok(value)
    Some(other) -> Error(WrongCapture(index, other, "a float"))
    None -> Error(MissingCapture(index, length(captures)))
  }
}

/// Get a String capture by index (0-based).
///
/// Returns the captured string value at the given index. Works for
/// both {string} (quoted) and {word} captures.
///
/// ## Parameters
///
/// - `captures`: List of captured values from StepContext
/// - `index`: 0-based index of the capture to retrieve
///
/// ## Example
///
/// ### Read a string capture <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/steps/get_string.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/steps.{type StepContext, format_step_error, get_string}
/// import gleam/result.{map_error}
///
/// pub fn step_string(
///   _value: String,
///   context: StepContext,
/// ) -> Result(String, String) {
///   get_string(context.captures, 0) |> map_error(format_step_error)
/// }
/// ```
///
pub fn get_string(
  captures captures: List(CapturedValue),
  index index: Int,
) -> Result(String, StepError) {
  case get_at_index(captures, index) {
    Some(CapturedString(value)) -> Ok(value)
    Some(CapturedWord(value)) -> Ok(value)
    Some(other) -> Error(WrongCapture(index, other, "a string"))
    None -> Error(MissingCapture(index, length(captures)))
  }
}

/// Get a word capture by index (0-based).
///
/// Returns the captured word value at the given index. Works for
/// both {word} and {} (anonymous) captures.
///
/// ## Parameters
///
/// - `captures`: List of captured values from StepContext
/// - `index`: 0-based index of the capture to retrieve
///
/// ## Example
///
/// ### Read a word capture <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/steps/get_word.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/steps.{type StepContext, format_step_error, get_word}
/// import gleam/result.{map_error}
///
/// pub fn step_word(
///   _value: String,
///   context: StepContext,
/// ) -> Result(String, String) {
///   get_word(context.captures, 0) |> map_error(format_step_error)
/// }
/// ```
///
pub fn get_word(
  captures captures: List(CapturedValue),
  index index: Int,
) -> Result(String, StepError) {
  case get_at_index(captures, index) {
    Some(CapturedWord(value)) -> Ok(value)
    Some(CapturedString(value)) -> Ok(value)
    Some(other) -> Error(WrongCapture(index, other, "a word"))
    None -> Error(MissingCapture(index, length(captures)))
  }
}

/// Get the number of captures.
///
/// Returns the total number of values captured from placeholders.
///
/// ## Parameters
///
/// - `captures`: List of captured values from StepContext
///
/// ## Example
///
/// ### Count the captures of a match <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/steps/find_step.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/steps.{
///   type StepContext, count_captures, find_step, format_step_error, get_int, given,
///   new,
/// }
/// import dream_test/gherkin/types.{GivenPhase}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult} as _
/// import gleam/result.{map_error, try}
///
/// pub fn item_count_step_has_one_capture() -> Result(AssertionResult, String) {
///   let registry = new(initial: 0) |> given("I have {int} items", step_count)
///
///   use matched <- try(
///     find_step(registry, GivenPhase, "I have 3 items")
///     |> map_error(format_step_error),
///   )
///
///   count_captures(matched.captures)
///   |> should
///   |> match_equal(1)
///   |> require_match("expected exactly one capture")
/// }
///
/// fn step_count(_count: Int, context: StepContext) -> Result(Int, String) {
///   get_int(context.captures, 0) |> map_error(format_step_error)
/// }
/// ```
///
pub fn count_captures(captures captures: List(CapturedValue)) -> Int {
  length(captures)
}

/// Format a step error at the boundary of a test or a report.
///
/// ## Example
///
/// ### Preserve the cause of a step error <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/errors/step_error_to_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_errors.{Invalid}
/// import dream_test/errors.{step_error_to_error}
/// import dream_test/gherkin/steps.{MissingCapture, format_step_error}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("StepError", [
///     it("preserves MissingCapture as the cause", fn() {
///       // Arrange
///       let cause = MissingCapture(2, 1)
///       // Act
///       let mapped = step_error_to_error(cause)
///       // Assert
///       mapped
///       |> should
///       |> match_equal(Invalid(format_step_error(cause), cause))
///       |> require_match(
///         "expected Invalid with the original MissingCapture cause",
///       )
///     }),
///   ])
/// }
/// ```
pub fn format_step_error(error: StepError) -> String {
  case error {
    InvalidDefinitions(errors) ->
      join(map(errors, format_definition_error), "\n")
    UndefinedStep(phase, text) -> format_undefined_step_message(phase, text)
    MissingCapture(index, count) -> format_missing_capture_message(count, index)
    WrongCapture(index, actual, expected) ->
      format_wrong_capture_message(index, actual, expected)
  }
}

fn tests_to_nodes(
  tests: List(SuiteTest(state)),
  registry: StepRegistry(state),
) -> List(dream_types.Node(state)) {
  case tests {
    [] -> []
    [suite_test, ..rest] ->
      append(
        suite_test_to_nodes(suite_test, registry),
        tests_to_nodes(rest, registry),
      )
  }
}

fn suite_test_to_nodes(
  suite_test: SuiteTest(state),
  registry: StepRegistry(state),
) -> List(dream_types.Node(state)) {
  case suite_test {
    Feature(feature) -> [
      dream_types.Group(
        name: feature.name,
        tags: feature.tags,
        tests: get_feature_tests(feature, registry, Some(feature.name)),
      ),
    ]
    Scenarios(feature) -> get_feature_tests(feature, registry, None)
    Group(name: name, tags: tags, tests: tests) -> [
      dream_types.Group(
        name: name,
        tags: tags,
        tests: tests_to_nodes(tests, registry),
      ),
    ]
    Node(node) -> [node]
  }
}

/// Add a Given or When step definition, or record a duplicate step
/// definition error.
fn add_action(
  registry: StepRegistry(state),
  phase: StepPhase,
  pattern: String,
  action: StepAction(state),
) -> StepRegistry(state) {
  case insert(registry.actions, phase, pattern, action) {
    Ok(updated) -> StepRegistry(..registry, actions: updated)
    Error(message) -> add_error(registry, message)
  }
}

fn add_error(
  registry: StepRegistry(state),
  message: DefinitionError,
) -> StepRegistry(state) {
  StepRegistry(..registry, errors_newest_first: [
    message,
    ..registry.errors_newest_first
  ])
}

fn find_registered_step(
  registry: StepRegistry(state),
  phase: StepPhase,
  text: String,
) -> Result(StepMatch(StepDefinition(state)), StepError) {
  case phase {
    ThenPhase -> find_check(registry, text)
    GivenPhase | WhenPhase -> find_action(registry, phase, text)
  }
}

fn find_action(
  registry: StepRegistry(state),
  phase: StepPhase,
  text: String,
) -> Result(StepMatch(StepDefinition(state)), StepError) {
  case lookup(registry.actions, phase, text) {
    Some(StepMatch(handler: action, captures: captures)) ->
      Ok(StepMatch(handler: Action(action), captures: captures))
    None -> Error(UndefinedStep(phase, text))
  }
}

fn find_check(
  registry: StepRegistry(state),
  text: String,
) -> Result(StepMatch(StepDefinition(state)), StepError) {
  case lookup(registry.checks, ThenPhase, text) {
    Some(StepMatch(handler: check, captures: captures)) ->
      Ok(StepMatch(handler: Check(check), captures: captures))
    None -> Error(UndefinedStep(ThenPhase, text))
  }
}

fn format_undefined_step_message(phase: StepPhase, text: String) -> String {
  "Undefined step: " <> phase_to_string(phase) <> " " <> text
}

// ============================================================================
// Internal Helpers
// ============================================================================

fn format_wrong_capture_message(
  index: Int,
  captured: CapturedValue,
  expected: String,
) -> String {
  "Capture "
  <> int.to_string(index)
  <> " is "
  <> format_capture(captured)
  <> ", not "
  <> expected
}

fn format_capture(captured: CapturedValue) -> String {
  case captured {
    CapturedInt(value) -> "the integer " <> int.to_string(value)
    CapturedFloat(value) -> "the float " <> float.to_string(value)
    CapturedString(value) -> "the string " <> inspect(value)
    CapturedWord(value) -> "the word " <> inspect(value)
  }
}

fn format_missing_capture_message(count: Int, index: Int) -> String {
  "No capture at index "
  <> int.to_string(index)
  <> ": the step has "
  <> format_capture_count(count)
}

fn format_capture_count(count: Int) -> String {
  case count {
    0 -> "no captures"
    1 -> "1 capture"
    _ -> int.to_string(count) <> " captures"
  }
}

fn get_at_index(items: List(a), index: Int) -> Option(a) {
  walk_to_index(items, index, 0)
}

fn walk_to_index(items: List(a), target: Int, current: Int) -> Option(a) {
  case items {
    [] -> None
    [head, ..] if current == target -> Some(head)
    [_, ..tail] -> walk_to_index(tail, target, current + 1)
  }
}

// ============================================================================
// Scenario tests
// ============================================================================

/// The tests of the scenarios of `feature`, and a group for each Rule.
/// `feature_group` is the name of the Feature when these nodes go into the
/// group of the Feature, and `None` when they go into another group.
fn get_feature_tests(
  feature: types.Feature,
  registry: StepRegistry(state),
  feature_group: Option(String),
) -> List(dream_types.Node(state)) {
  let scope =
    ScenarioScope(
      feature_name: feature.name,
      feature_group: feature_group,
      source: feature.source,
      registry: registry,
      rule_group: None,
      background_steps: get_background_steps(feature.background),
    )
  let scenario_nodes = scenarios_to_nodes(scope, feature.scenarios, [])
  let rule_nodes = rules_to_nodes(scope, feature.rules, [])
  append(scenario_nodes, rule_nodes)
}

fn get_background_steps(background: Option(Background)) -> List(Step) {
  case background {
    Some(background) -> background.steps
    None -> []
  }
}

fn rules_to_nodes(
  scope: ScenarioScope(state),
  rules: List(Rule),
  nodes_newest_first: List(dream_types.Node(state)),
) -> List(dream_types.Node(state)) {
  case rules {
    [] -> reverse(nodes_newest_first)
    [rule, ..rest] ->
      rules_to_nodes(scope, rest, [
        rule_to_node(scope, rule),
        ..nodes_newest_first
      ])
  }
}

fn rule_to_node(
  scope: ScenarioScope(state),
  rule: Rule,
) -> dream_types.Node(state) {
  let group_name = trim_end("Rule: " <> rule.name)
  let rule_scope =
    ScenarioScope(
      ..scope,
      rule_group: Some(group_name),
      background_steps: append(
        scope.background_steps,
        get_background_steps(rule.background),
      ),
    )
  dream_types.Group(
    name: group_name,
    tags: rule.tags,
    tests: scenarios_to_nodes(rule_scope, rule.scenarios, []),
  )
}

fn scenarios_to_nodes(
  scope: ScenarioScope(state),
  scenarios: List(Scenario),
  nodes_newest_first: List(dream_types.Node(state)),
) -> List(dream_types.Node(state)) {
  case scenarios {
    [] -> reverse(nodes_newest_first)
    [scenario, ..rest] ->
      scenarios_to_nodes(
        scope,
        rest,
        join_reversed(scenario_to_nodes(scope, scenario), nodes_newest_first),
      )
  }
}

fn join_reversed(items: List(a), collected: List(a)) -> List(a) {
  case items {
    [] -> collected
    [item, ..rest] -> join_reversed(rest, [item, ..collected])
  }
}

fn scenario_to_nodes(
  scope: ScenarioScope(state),
  scenario: Scenario,
) -> List(dream_types.Node(state)) {
  case scenario.examples {
    [] -> [
      scenario_node(
        scope,
        ScenarioRun(
          name: scenario.name,
          tags: scenario.tags,
          steps: scenario.steps,
        ),
      ),
    ]
    examples -> examples_to_nodes(scope, scenario, examples, 1, [])
  }
}

/// A number that no other scenario in the BEAM instance gets: each call
/// gives a new, larger number. It makes the scenario id unique in the run,
/// also across separately built suites.
fn scenario_number() -> String {
  int.to_string(create_unique_integer([Positive, Monotonic]))
}

@external(erlang, "erlang", "unique_integer")
fn create_unique_integer(options: List(UniqueIntegerOption)) -> Int

fn scenario_node(
  scope: ScenarioScope(state),
  run: ScenarioRun,
) -> dream_types.Node(state) {
  let full_name =
    flatten([
      [scope.feature_name],
      option.values([scope.rule_group]),
      [run.name],
    ])
  let scenario_id = join(full_name, "::") <> "#" <> scenario_number()
  let all_steps = set_background(scope.background_steps, run.steps)
  let registry = scope.registry

  Test(
    name: run.name,
    tags: run.tags,
    kind: GherkinScenario(
      scenario_id: scenario_id,
      feature: scope.feature_group,
      rule: scope.rule_group,
    ),
    run: WithInput(fn(start) {
      run_scenario(
        ScenarioExecution(
          scenario_id: scenario_id,
          source: scope.source,
          registry: registry,
        ),
        all_steps,
        start,
      )
    }),
    timeout_ms: None,
    source: scope.source,
  )
}

/// The steps of a test: the Background steps, then the scenario steps. A
/// scenario with no steps runs no Background steps, as in the official
/// Gherkin compiler.
fn set_background(
  background_steps: List(Step),
  scenario_steps: List(Step),
) -> List(Step) {
  case scenario_steps {
    [] -> []
    _ -> append(background_steps, scenario_steps)
  }
}

/// Build the tests of every row of every Examples table. `index` counts the
/// rows of all tables of the scenario, from 1.
fn examples_to_nodes(
  scope: ScenarioScope(state),
  scenario: Scenario,
  examples: List(Examples),
  index: Int,
  nodes_newest_first: List(dream_types.Node(state)),
) -> List(dream_types.Node(state)) {
  case examples {
    [] -> reverse(nodes_newest_first)
    [Examples(table: None, ..), ..rest] ->
      examples_to_nodes(scope, scenario, rest, index, nodes_newest_first)
    [Examples(table: Some(table), ..) as section, ..rest] ->
      add_example_rows(
        scope,
        scenario,
        section,
        table,
        rest,
        index,
        nodes_newest_first,
      )
  }
}

fn rows_to_nodes(
  scope: ScenarioScope(state),
  rows: ExampleRows,
  values: List(List(String)),
  index: Int,
  nodes_newest_first: List(dream_types.Node(state)),
) -> #(Int, List(dream_types.Node(state))) {
  case values {
    [] -> #(index, nodes_newest_first)
    [row, ..rest] -> {
      let substitutions = zip(rows.headers, row)
      let run =
        ScenarioRun(
          name: apply_placeholders(rows.scenario.name, substitutions)
            <> " ("
            <> format_example_label(rows, index)
            <> ")",
          tags: append(rows.scenario.tags, rows.section.tags),
          steps: apply_steps(rows.scenario.steps, substitutions),
        )
      rows_to_nodes(scope, rows, rest, index + 1, [
        scenario_node(scope, run),
        ..nodes_newest_first
      ])
    }
  }
}

fn format_example_label(rows: ExampleRows, index: Int) -> String {
  case rows.section.name {
    "" -> "Example " <> int.to_string(index)
    name -> name <> ", Example " <> int.to_string(index)
  }
}

// Example values replace `<header>` placeholders in the scenario name, the
// step texts, the DocStrings and the DataTable cells. The headers replace in
// column order, as in the official Gherkin compiler.

fn apply_steps(
  steps: List(Step),
  substitutions: List(#(String, String)),
) -> List(Step) {
  apply_steps_loop(steps, substitutions, [])
}

fn apply_steps_loop(
  steps: List(Step),
  substitutions: List(#(String, String)),
  reversed: List(Step),
) -> List(Step) {
  case steps {
    [] -> reverse(reversed)
    [step, ..rest] ->
      apply_steps_loop(rest, substitutions, [
        apply_step(step, substitutions),
        ..reversed
      ])
  }
}

fn apply_step(step: Step, substitutions: List(#(String, String))) -> Step {
  Step(
    keyword: step.keyword,
    text: apply_placeholders(step.text, substitutions),
    doc_string: apply_doc_string(step.doc_string, substitutions),
    data_table: apply_data_table(step.data_table, substitutions),
    line: step.line,
  )
}

fn apply_doc_string(
  doc_string: Option(DocString),
  substitutions: List(#(String, String)),
) -> Option(DocString) {
  case doc_string {
    Some(DocString(content, content_type)) ->
      Some(DocString(
        content: apply_placeholders(content, substitutions),
        content_type: apply_content_type(content_type, substitutions),
      ))
    None -> None
  }
}

fn apply_content_type(
  content_type: Option(String),
  substitutions: List(#(String, String)),
) -> Option(String) {
  case content_type {
    Some(media_type) -> Some(apply_placeholders(media_type, substitutions))
    None -> None
  }
}

fn apply_data_table(
  data_table: Option(DataTable),
  substitutions: List(#(String, String)),
) -> Option(DataTable) {
  case data_table {
    Some(DataTable(rows)) ->
      Some(DataTable(rows: apply_rows(rows, substitutions, [])))
    None -> None
  }
}

fn apply_rows(
  rows: List(List(String)),
  substitutions: List(#(String, String)),
  rows_newest_first: List(List(String)),
) -> List(List(String)) {
  case rows {
    [] -> reverse(rows_newest_first)
    [row, ..rest] ->
      apply_rows(rest, substitutions, [
        apply_cells(row, substitutions, []),
        ..rows_newest_first
      ])
  }
}

fn apply_cells(
  cells: List(String),
  substitutions: List(#(String, String)),
  cells_newest_first: List(String),
) -> List(String) {
  case cells {
    [] -> reverse(cells_newest_first)
    [cell, ..rest] ->
      apply_cells(rest, substitutions, [
        apply_placeholders(cell, substitutions),
        ..cells_newest_first
      ])
  }
}

fn apply_placeholders(
  text: String,
  substitutions: List(#(String, String)),
) -> String {
  case substitutions {
    [] -> text
    [#(header, value), ..rest] ->
      apply_placeholders(replace(text, "<" <> header <> ">", value), rest)
  }
}

// ============================================================================
// Scenario Execution
// ============================================================================

fn run_scenario(
  execution: ScenarioExecution(state),
  steps: List(Step),
  start: state,
) -> Result(AssertionResult, String) {
  case validate(execution.registry) {
    Ok(Nil) -> Ok(find_and_execute(execution, steps, start))
    Error(message) -> Ok(build_step_failure(format_step_error(message)))
  }
}

fn find_and_execute(
  execution: ScenarioExecution(state),
  steps: List(Step),
  start: state,
) -> AssertionResult {
  case find_phases(steps, None, []) {
    Ok(phased_steps) -> run_steps(execution, phased_steps, start)
    Error(#(step, message)) ->
      get_in_step(build_step_failure(message), execution.source, step)
  }
}

fn find_phases(
  steps: List(Step),
  previous: Option(types.StepPhase),
  phased_newest_first: List(#(Step, types.StepPhase)),
) -> Result(List(#(Step, types.StepPhase)), #(Step, String)) {
  case steps {
    [] -> Ok(reverse(phased_newest_first))
    [step, ..rest] -> find_step_phase(step, rest, previous, phased_newest_first)
  }
}

fn find_step_phase(
  step: Step,
  rest: List(Step),
  previous: Option(types.StepPhase),
  phased_newest_first: List(#(Step, types.StepPhase)),
) -> Result(List(#(Step, types.StepPhase)), #(Step, String)) {
  case find_phase(step.keyword, previous) {
    Ok(phase) ->
      find_phases(rest, Some(phase), [#(step, phase), ..phased_newest_first])
    Error(MissingPhase(keyword)) ->
      Error(#(
        step,
        format_no_previous_step_message(Step(..step, keyword: keyword)),
      ))
  }
}

fn format_no_previous_step_message(step: Step) -> String {
  "\""
  <> keyword_to_string(step.keyword)
  <> " "
  <> step.text
  <> "\" has no step before it. And, But and * take the phase of the step before them, so the first step of a Background, or of a Scenario with no Background steps, must use Given, When or Then."
}

fn run_steps(
  execution: ScenarioExecution(state),
  phased_steps: List(#(Step, types.StepPhase)),
  state: state,
) -> AssertionResult {
  case phased_steps {
    [] -> AssertionOk
    [#(step, phase), ..rest] ->
      walk_after(execution, run_step(execution, step, phase, state), rest)
  }
}

fn walk_after(
  execution: ScenarioExecution(state),
  outcome: StepOutcome(state),
  rest: List(#(Step, types.StepPhase)),
) -> AssertionResult {
  case outcome {
    Continue(state) -> run_steps(execution, rest, state)
    Stop(result) -> result
  }
}

fn run_step(
  execution: ScenarioExecution(state),
  step: Step,
  phase: types.StepPhase,
  state: state,
) -> StepOutcome(state) {
  case find_step(execution.registry, phase, step.text) {
    Ok(match) ->
      run_definition(
        match.handler,
        build_step_context(execution, match, step),
        state,
      )
    Error(message) -> Stop(build_step_failure(format_step_error(message)))
  }
  |> located(execution.source, step)
}

/// Run a step definition. A crash of the step function stops the scenario
/// with the operator `crash`, so the failure can name the step.
fn run_definition(
  definition: StepDefinition(state),
  context: StepContext,
  state: state,
) -> StepOutcome(state) {
  case
    run_catching(
      run_step_definition,
      DefinitionCall(definition, context, state),
    )
    |> result.map_error(format_sandbox_error)
  {
    Ok(outcome) -> outcome
    Error(reason) ->
      Stop(
        AssertionFailed(AssertionFailure(
          operator: "crash",
          message: reason,
          payload: None,
        )),
      )
  }
}

fn run_step_definition(call: DefinitionCall(state)) -> StepOutcome(state) {
  case call.definition {
    Action(run) -> action_outcome(run(call.state, call.context))
    Check(run) -> check_outcome(run(call.state, call.context), call.state)
  }
}

/// The outcome with the step named in its failure, if it failed.
fn located(
  outcome: StepOutcome(state),
  source: Option(String),
  step: Step,
) -> StepOutcome(state) {
  case outcome {
    Stop(result) -> Stop(get_in_step(result, source, step))
    Continue(_) -> outcome
  }
}

/// A failed result with the step in its payload: a `StepFailure` that holds
/// the payload of the failure. Other results stay the same.
fn get_in_step(
  result: AssertionResult,
  source: Option(String),
  step: Step,
) -> AssertionResult {
  case result {
    AssertionFailed(failure) ->
      AssertionFailed(
        AssertionFailure(
          ..failure,
          payload: Some(StepFailure(
            keyword: keyword_to_string(step.keyword),
            text: step.text,
            file: source,
            line: step.line,
            cause: failure.payload,
          )),
        ),
      )
    _ -> result
  }
}

fn action_outcome(result: Result(state, String)) -> StepOutcome(state) {
  case result {
    Ok(new_state) -> Continue(new_state)
    Error(message) -> Stop(build_step_failure(message))
  }
}

fn check_outcome(
  result: Result(AssertionResult, String),
  state: state,
) -> StepOutcome(state) {
  case result {
    Ok(AssertionOk) -> Continue(state)
    Ok(failure) -> Stop(failure)
    Error(message) -> Stop(build_step_failure(message))
  }
}

fn build_step_failure(message: String) -> AssertionResult {
  AssertionFailed(AssertionFailure(
    operator: "step",
    message: message,
    payload: None,
  ))
}

fn build_step_context(
  execution: ScenarioExecution(state),
  match: StepMatch(StepDefinition(state)),
  step: Step,
) -> StepContext {
  StepContext(
    captures: match.captures,
    table: get_table_from_step(step),
    doc_string: get_doc_string_from_step(step),
    scenario_id: execution.scenario_id,
  )
}

fn get_table_from_step(step: Step) -> Option(List(List(String))) {
  case step.data_table {
    Some(DataTable(rows)) -> Some(rows)
    None -> None
  }
}

fn get_doc_string_from_step(step: Step) -> Option(String) {
  case step.doc_string {
    Some(DocString(content, _)) -> Some(content)
    None -> None
  }
}

fn add_example_rows(
  scope: ScenarioScope(state),
  scenario: Scenario,
  section: Examples,
  table: ExamplesTable,
  rest: List(Examples),
  index: Int,
  nodes_newest_first: List(dream_types.Node(state)),
) -> List(dream_types.Node(state)) {
  let rows =
    ExampleRows(scenario: scenario, section: section, headers: table.headers)
  let #(next_index, nodes) =
    rows_to_nodes(scope, rows, table.rows, index, nodes_newest_first)
  examples_to_nodes(scope, scenario, rest, next_index, nodes)
}
