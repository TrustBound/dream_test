//// Discover and load Gherkin `.feature` files.
////
//// Use this module to:
//// - find `.feature` files via a glob pattern
//// - parse them (`load`) for inspection, or
//// - convert them into runnable `TestSuite`s (`to_suite`) after you attach a
////   step registry (your Given/When/Then handlers) with `set_registry`.
////
//// ## Example
////
//// ### Run all cart feature files <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/discover/module.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/gherkin/discover.{features, load_feature_suite, set_registry}
//// import dream_test/gherkin/steps.{type StepContext, format_step_error, get_int}
//// import dream_test/matchers.{match_equal, require_match, should}
//// import dream_test/suite.{type TestSuite}
//// import dream_test/types.{type AssertionResult}
//// import gleam/result.{map_error, try}
////
//// pub type Cart {
////   Cart(server_running: Bool, items: Int)
//// }
////
//// pub fn cart_features() -> TestSuite {
////   // Define the steps and the state each scenario starts from
////   let steps =
////     steps.new(initial: Cart(server_running: False, items: 0))
////     |> steps.given("the server is running", step_server_running)
////     |> steps.given("the cart is empty", step_empty_cart)
////     |> steps.when("I add {int} items", step_add_items)
////     |> steps.then("the cart should have {int} items", step_verify_count)
////
////   // Discover and load all .feature files
////   features("test/*.feature")
////   |> set_registry(steps)
////   |> load_feature_suite("cart_features")
//// }
////
//// fn step_server_running(
////   cart: Cart,
////   _context: StepContext,
//// ) -> Result(Cart, String) {
////   Ok(Cart(..cart, server_running: True))
//// }
////
//// fn step_empty_cart(cart: Cart, _context: StepContext) -> Result(Cart, String) {
////   Ok(Cart(..cart, items: 0))
//// }
////
//// fn step_add_items(cart: Cart, context: StepContext) -> Result(Cart, String) {
////   use added <- try(get_int(context.captures, 0) |> map_error(format_step_error))
////   Ok(Cart(..cart, items: cart.items + added))
//// }
////
//// fn step_verify_count(
////   cart: Cart,
////   context: StepContext,
//// ) -> Result(AssertionResult, String) {
////   use expected <- try(
////     get_int(context.captures, 0) |> map_error(format_step_error),
////   )
////   cart.items
////   |> should
////   |> match_equal(expected)
////   |> require_match("Cart count mismatch")
//// }
//// ```

import dream_test/gherkin/parser.{
  type FeatureFileError, InvalidFeatureFilePattern, NoMatchingFeatureFiles,
  feature_file_error_to_string, parse_file,
}
import dream_test/gherkin/steps.{type StepRegistry, build_suite}
import dream_test/gherkin/types as gherkin_types
import dream_test/suite.{type TestSuite, build_from_tree, join}
import dream_test/types.{
  type AssertionResult, type Node, AssertionFailed, AssertionFailure, NoInput,
  Test, Tree, Unit,
}
import gleam/list.{append, fold, map, reverse}
import gleam/option.{None, Some}
import gleam/result.{unwrap}

// ============================================================================
// Types
// ============================================================================

/// Builder for discovering and loading feature files.
///
/// Use `features()` to create a discovery. Pipe it into `find_files` or
/// `load` to inspect the files, or into `set_registry()` and then
/// `build_suite()` to build a runnable `TestSuite`.
///
/// This is opaque so callers can’t depend on internal fields that may change.
pub opaque type FeatureDiscovery {
  FeatureDiscovery(
    /// Glob pattern for finding feature files
    pattern: String,
  )
}

/// A feature discovery with a step registry attached.
///
/// `set_registry` gives this value, and `to_suite` takes it. A suite thus
/// always has the step definitions it needs to run its scenarios.
///
/// ## Example
///
/// ### Build a suite from feature files <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/discover/to_suite.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/discover.{features, load_feature_suite, set_registry}
/// import dream_test/gherkin/steps.{type StepRegistry}
/// import dream_test/suite.{type TestSuite}
///
/// pub fn cart_features(steps: StepRegistry(state)) -> TestSuite {
///   // Discover and load all .feature files
///   features("test/*.feature")
///   |> set_registry(steps)
///   |> load_feature_suite("cart_features")
/// }
/// ```
///
/// This is opaque so callers can’t depend on internal fields that may change.
/// `state` is the scenario state type of the step registry.
pub opaque type RunnableDiscovery(state) {
  RunnableDiscovery(
    /// Glob pattern for finding feature files
    pattern: String,
    /// Step definitions used to run the scenarios
    registry: StepRegistry(state),
  )
}

/// Result of loading features, containing both successes and errors.
///
/// This is useful if you want to control how parse errors are handled rather
/// than converting them to failing tests.
///
/// ## Fields
///
/// - `features`: successfully parsed feature values
/// - `errors`: one `parser.FeatureFileError` for each file that could not be
///   read or parsed. Use `parser.feature_file_error_to_string` to get the
///   message (`"path: line N: ..."`).
pub type LoadResult {
  /// Keep the suites that loaded alongside any discovery or load errors.
  LoadResult(
    features: List(gherkin_types.Feature),
    errors: List(FeatureFileError),
  )
}

/// A pattern that matches no files, or that cannot be searched: the
/// error, the tag of its failing test, and the run of that test.
type MissingFiles {
  MissingFiles(
    error: FeatureFileError,
    tag: String,
    run: fn() -> Result(AssertionResult, String),
  )
}

/// A feature file that did not parse: its path and the parser message.
type ParseFailure {
  ParseFailure(path: String, error: FeatureFileError)
}

/// The features that parsed and the files that did not, in file order.
type ParsedFeatures {
  ParsedFeatures(
    features: List(gherkin_types.Feature),
    failures: List(ParseFailure),
  )
}

// ============================================================================
// Builder API
// ============================================================================

/// Start discovering features matching a glob pattern.
///
/// The pattern uses the glob syntax of Erlang’s `filelib:wildcard/1`: `*`,
/// `?`, `**`, `[...]` and `{a,b}`. A relative pattern is read from the
/// current directory.
///
/// ## Example
///
/// ### Find feature files by a pattern <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/discover/features.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/discover.{type FeatureDiscovery, features}
///
/// pub fn feature_files() -> FeatureDiscovery {
///   features("test/*.feature")
/// }
/// ```
///
/// ## Parameters
///
/// - `pattern`: glob pattern used to find `.feature` files
///
/// ## Returns
///
/// A `FeatureDiscovery` builder you can pipe into `set_registry`, `load`,
/// or `find_files`.
pub fn features(pattern pattern: String) -> FeatureDiscovery {
  FeatureDiscovery(pattern: pattern)
}

/// Attach a step registry to the discovery.
///
/// The step registry is the set of step definitions (Given/When/Then steps)
/// used to execute scenarios. `to_suite` takes the `RunnableDiscovery` that
/// this function gives, so a suite cannot exist without step definitions.
///
/// ## Example
///
/// ### Attach steps and build a suite <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/discover/module.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/discover.{features, load_feature_suite, set_registry}
/// import dream_test/gherkin/steps.{type StepContext, format_step_error, get_int}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/suite.{type TestSuite}
/// import dream_test/types.{type AssertionResult}
/// import gleam/result.{map_error, try}
///
/// pub type Cart {
///   Cart(server_running: Bool, items: Int)
/// }
///
/// pub fn cart_features() -> TestSuite {
///   // Define the steps and the state each scenario starts from
///   let steps =
///     steps.new(initial: Cart(server_running: False, items: 0))
///     |> steps.given("the server is running", step_server_running)
///     |> steps.given("the cart is empty", step_empty_cart)
///     |> steps.when("I add {int} items", step_add_items)
///     |> steps.then("the cart should have {int} items", step_verify_count)
///
///   // Discover and load all .feature files
///   features("test/*.feature")
///   |> set_registry(steps)
///   |> load_feature_suite("cart_features")
/// }
///
/// fn step_server_running(
///   cart: Cart,
///   _context: StepContext,
/// ) -> Result(Cart, String) {
///   Ok(Cart(..cart, server_running: True))
/// }
///
/// fn step_empty_cart(cart: Cart, _context: StepContext) -> Result(Cart, String) {
///   Ok(Cart(..cart, items: 0))
/// }
///
/// fn step_add_items(cart: Cart, context: StepContext) -> Result(Cart, String) {
///   use added <- try(get_int(context.captures, 0) |> map_error(format_step_error))
///   Ok(Cart(..cart, items: cart.items + added))
/// }
///
/// fn step_verify_count(
///   cart: Cart,
///   context: StepContext,
/// ) -> Result(AssertionResult, String) {
///   use expected <- try(
///     get_int(context.captures, 0) |> map_error(format_step_error),
///   )
///   cart.items
///   |> should
///   |> match_equal(expected)
///   |> require_match("Cart count mismatch")
/// }
/// ```
///
/// ## Parameters
///
/// - `discovery`: a `FeatureDiscovery` created with `features`
/// - `registry`: step definitions used to execute scenarios
///
/// ## Returns
///
/// A `RunnableDiscovery` to pipe into `to_suite`.
pub fn set_registry(
  discovery discovery: FeatureDiscovery,
  registry registry: StepRegistry(state),
) -> RunnableDiscovery(state) {
  RunnableDiscovery(pattern: discovery.pattern, registry: registry)
}

/// Build a TestSuite from discovered features.
///
/// Parse errors are converted into failing unit tests tagged with
/// `"parse-error"`. A pattern that matches no files gives one failing test
/// tagged `"no-feature-files"`, named
/// `No feature files match the pattern "<pattern>"`. A pattern that cannot
/// be searched gives one failing test tagged `"invalid-feature-pattern"`,
/// named
/// `Cannot search for feature files with the pattern "<pattern>": <reason>`.
///
/// ## What does this produce?
///
/// The returned suite contains one test per scenario. Each test runs the
/// scenario’s steps using the provided step registry.
///
/// ## Example
///
/// ### Build a suite from feature files <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/discover/to_suite.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/discover.{features, load_feature_suite, set_registry}
/// import dream_test/gherkin/steps.{type StepRegistry}
/// import dream_test/suite.{type TestSuite}
///
/// pub fn cart_features(steps: StepRegistry(state)) -> TestSuite {
///   // Discover and load all .feature files
///   features("test/*.feature")
///   |> set_registry(steps)
///   |> load_feature_suite("cart_features")
/// }
/// ```
///
/// ## Parameters
///
/// - `discovery`: a `RunnableDiscovery` from `set_registry`
/// - `suite_name`: name to show for the top-level suite/group in reports
///
/// ## Returns
///
/// A `TestSuite` containing one test per discovered scenario, plus failing
/// tests for any parse errors (tagged `"parse-error"`), or one failing test
/// when no file matches (tagged `"no-feature-files"`) or the pattern cannot
/// be searched (tagged `"invalid-feature-pattern"`).
pub fn load_feature_suite(
  discovery discovery: RunnableDiscovery(state),
  suite_name suite_name: String,
) -> TestSuite {
  let found = load_feature_paths(discovery.pattern)
  let parsed = parse_all_features(unwrap(found, []))

  let features = map(parsed.features, steps.Feature)
  let error_nodes = errors_to_nodes(parsed.failures, [])
  let missing_nodes = build_missing_files_nodes(discovery.pattern, found)
  join(name: suite_name, suites: [
    build_from_tree(Tree(
      initial: Nil,
      name: suite_name,
      tags: [],
      tests: append(error_nodes, missing_nodes),
    )),
    build_suite(
      registry: discovery.registry,
      name: suite_name,
      tags: [],
      tests: features,
    ),
  ])
}

/// Load features and return detailed results.
///
/// This does **not** require a step registry because it only discovers files
/// and parses Gherkin syntax. Step definitions are only needed when you want to
/// execute scenarios (`to_suite`).
///
/// ## Example
///
/// ### Load and parse feature files <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/discover/load.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/discover.{features, load}
/// import dream_test/matchers.{match_length, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn load_parses_one_feature() -> Result(AssertionResult, String) {
///   let result = features("test/*.feature") |> load()
///
///   result.features
///   |> should
///   |> match_length(1)
///   |> require_match("expected one parsed feature")
/// }
/// ```
///
/// ## Parameters
///
/// - `discovery`: a `FeatureDiscovery` created with `features`
///
/// ## Returns
///
/// A `LoadResult` containing parsed features and any parse errors. A pattern
/// that matches no files gives the error
/// `parser.NoMatchingFeatureFiles(pattern)`, and a pattern that cannot be
/// searched gives `parser.InvalidFeatureFilePattern(pattern, reason)`.
pub fn load(discovery discovery: FeatureDiscovery) -> LoadResult {
  let found = load_feature_paths(discovery.pattern)
  let parsed = parse_all_features(unwrap(found, []))
  LoadResult(
    features: parsed.features,
    errors: append(
      get_missing_files_errors(discovery.pattern, found),
      map(parsed.failures, failure_error),
    ),
  )
}

/// Get the list of files matching the discovery pattern.
///
/// This is a pure discovery step; files are not parsed.
///
/// ## Example
///
/// ### List matching feature files <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/gherkin/discover/list_files.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/gherkin/discover.{features, find_files}
/// import dream_test/matchers.{contain, match_ok, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn list_files_finds_the_cart_feature() -> Result(AssertionResult, String) {
///   features("test/*.feature")
///   |> find_files()
///   |> should
///   |> match_ok()
///   |> contain("test/cart.feature")
///   |> require_match("expected list_files to include test/cart.feature")
/// }
/// ```
///
/// ## Parameters
///
/// - `discovery`: a `FeatureDiscovery` created with `features`
///
/// ## Returns
///
/// `Ok` with the file paths that match the glob pattern. A pattern that
/// matches no files gives `Ok([])`. A pattern that cannot be searched gives
/// `Error(parser.InvalidFeatureFilePattern(pattern, reason))`.
pub fn find_files(
  discovery discovery: FeatureDiscovery,
) -> Result(List(String), FeatureFileError) {
  load_feature_paths(discovery.pattern)
}

// ============================================================================
// Internal Helpers
// ============================================================================

fn load_feature_paths(
  pattern: String,
) -> Result(List(String), FeatureFileError) {
  case wildcard(pattern) {
    Ok(files) -> Ok(files)
    Error(reason) ->
      Error(InvalidFeatureFilePattern(pattern: pattern, reason: reason))
  }
}

/// A pattern that matches no files, or that cannot be searched, is an
/// error, so a wrong pattern cannot give a run that passes with no tests.
/// The failing test for a pattern that matches no files is tagged
/// `no-feature-files`. The failing test for a pattern that cannot be
/// searched is tagged `invalid-feature-pattern`.
fn get_missing_files(
  pattern: String,
  found: Result(List(String), FeatureFileError),
) -> List(MissingFiles) {
  case found {
    Error(error) -> [
      MissingFiles(
        error: error,
        tag: "invalid-feature-pattern",
        run: invalid_pattern_test_run,
      ),
    ]
    Ok([]) -> [
      MissingFiles(
        error: NoMatchingFeatureFiles(pattern: pattern),
        tag: "no-feature-files",
        run: no_feature_files_test_run,
      ),
    ]
    Ok(_) -> []
  }
}

fn get_missing_files_errors(
  pattern: String,
  found: Result(List(String), FeatureFileError),
) -> List(FeatureFileError) {
  map(get_missing_files(pattern, found), missing_files_error)
}

fn missing_files_error(missing: MissingFiles) -> FeatureFileError {
  missing.error
}

fn build_missing_files_nodes(
  pattern: String,
  found: Result(List(String), FeatureFileError),
) -> List(Node(Nil)) {
  map(get_missing_files(pattern, found), build_missing_files_node)
}

fn build_missing_files_node(missing: MissingFiles) -> Node(Nil) {
  Test(
    name: feature_file_error_to_string(missing.error),
    tags: [missing.tag],
    kind: Unit,
    run: NoInput(missing.run),
    timeout_ms: None,
    source: None,
  )
}

fn no_feature_files_test_run() -> Result(AssertionResult, String) {
  Ok(
    AssertionFailed(AssertionFailure(
      operator: "discover",
      message: "No feature files found for the pattern (see test name for the cause)",
      payload: None,
    )),
  )
}

fn invalid_pattern_test_run() -> Result(AssertionResult, String) {
  Ok(
    AssertionFailed(AssertionFailure(
      operator: "discover",
      message: "The feature file pattern cannot be searched (see test name for the cause)",
      payload: None,
    )),
  )
}

fn parse_all_features(files: List(String)) -> ParsedFeatures {
  let reversed =
    fold(files, ParsedFeatures(features: [], failures: []), parse_into)
  ParsedFeatures(
    features: reverse(reversed.features),
    failures: reverse(reversed.failures),
  )
}

/// Parse one file and put the result at the front of the matching list.
fn parse_into(parsed: ParsedFeatures, path: String) -> ParsedFeatures {
  case parse_file(path) {
    Ok(feature) ->
      ParsedFeatures(..parsed, features: [feature, ..parsed.features])
    Error(error) ->
      ParsedFeatures(..parsed, failures: [
        ParseFailure(path: path, error: error),
        ..parsed.failures
      ])
  }
}

fn failure_error(failure: ParseFailure) -> FeatureFileError {
  failure.error
}

/// A parse error starts with the path, and a read error names the path, so
/// the message is complete.
fn format_parse_failure(failure: ParseFailure) -> String {
  feature_file_error_to_string(failure.error)
}

fn error_to_node(failure: ParseFailure) -> Node(Nil) {
  Test(
    name: "Parse Error: " <> format_parse_failure(failure),
    tags: ["parse-error"],
    kind: Unit,
    run: NoInput(parse_error_test_run),
    timeout_ms: None,
    source: Some(failure.path),
  )
}

fn parse_error_test_run() -> Result(AssertionResult, String) {
  Ok(parse_error_assertion())
}

fn parse_error_assertion() -> AssertionResult {
  AssertionFailed(AssertionFailure(
    operator: "parse",
    message: "Failed to parse feature file (see test name for details)",
    payload: None,
  ))
}

fn errors_to_nodes(
  failures: List(ParseFailure),
  reversed: List(Node(Nil)),
) -> List(Node(Nil)) {
  case failures {
    [] -> reverse(reversed)
    [failure, ..rest] ->
      errors_to_nodes(rest, [error_to_node(failure), ..reversed])
  }
}

// ============================================================================
// FFI
// ============================================================================

/// Find files matching a glob pattern using Erlang's filelib:wildcard/1.
@external(erlang, "dream_test_gherkin_discover_ffi", "wildcard")
fn wildcard(pattern: String) -> Result(List(String), String)
