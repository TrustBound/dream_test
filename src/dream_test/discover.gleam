//// Test module discovery for Dream Test.
////
//// This module provides an ergonomic way to discover test modules at runtime
//// (compiled `.beam` modules) and load their `tests/0` suites without having to
//// manually import every module.
////
//// ## Mental model
////
//// - You provide one or more **module path globs** (e.g. `"unit/**_test.gleam"`).
//// - Dream Test finds matching modules under `./test/` that export `tests/0`.
//// - It calls `tests/0` to get `TestSuite` values.
//// - A module can return any suite: from `unit`, from `unit_context` with
////   its own context, or a Gherkin feature. Each suite keeps its own
////   context and setup.
////
//// ## Example
////
//// ### Discover test modules and run them <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/discover/new.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/discover.{add_path, load_suites}
//// import dream_test/reporters/bdd
//// import dream_test/reporters/progress
//// import dream_test/runner.{
////   run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
//// }
//// import dream_test/types.{type RunReport}
////
//// pub fn main() -> RunReport {
////   let suites =
////     discover.new()
////     |> add_path("snippets/unit/**.gleam")
////     |> load_suites()
////
////   runner.new(suites)
////   |> set_progress_reporter(progress.new())
////   |> set_results_reporters([bdd.new()])
////   |> set_exit_on_failure()
////   |> run()
//// }
//// ```
////
//// <sub>Note: discovery requires compiled BEAM modules.</sub>

import dream_test/suite.{type TestSuite}
import dream_test/types.{
  type AssertionResult, type Node, AssertionFailed, AssertionFailure, NoInput,
  Test, Tree, Unit,
}
import gleam/list.{append, contains, fold, is_empty, reverse}
import gleam/option.{None}
import gleam/result.{values}
import gleam/string.{ends_with, join, replace, trim}

// ============================================================================
// Types
// ============================================================================

/// Builder for discovering test modules and loading their suites.
///
/// Discovery is built incrementally by adding one or more module-path glob
/// patterns (see `from_path` / `tests`).
///
/// `TestDiscovery` is **opaque**: you can only build/consume it through the
/// functions in this module.
///
/// ## Example
///
/// ### Load the suites of a pattern <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/discover/test_discovery.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/discover.{type LoadResult, load, tests}
///
/// pub fn load_unit_snippets() -> LoadResult {
///   tests("snippets/unit/**.gleam")
///   |> load()
/// }
/// ```
pub opaque type TestDiscovery {
  TestDiscovery(patterns: List(String))
}

/// Result of loading suites, containing both successes and errors.
///
/// This is returned by `load` so callers can decide how to handle errors:
/// return them, log them, or convert them into failing suites via `load_suites`.
///
/// ## Fields
///
/// - `suites`: successfully loaded suites
/// - `errors`: discovery or load errors (human-readable strings)
///
/// ## Example
///
/// ### Take the loaded suites <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/discover/load_result.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/discover.{LoadResult, load, tests}
/// import dream_test/suite.{type TestSuite}
///
/// pub fn loaded_suites() -> List(TestSuite) {
///   let LoadResult(suites: suites, errors: _errors) =
///     tests("snippets/**.gleam")
///     |> load()
///   suites
/// }
/// ```
pub type LoadResult {
  /// Keep the suites that loaded alongside any discovery or load errors.
  LoadResult(suites: List(TestSuite), errors: List(String))
}

/// The errors from all patterns that failed during discovery, in search order.
pub type DiscoveryError {
  /// The runtime reports one diagnostic for each pattern it could not search.
  SearchFailed(reasons: List(String))
}

// ============================================================================
// Builder API
// ============================================================================

/// Create an empty discovery builder.
///
/// Most users will start with `tests(pattern)` instead.
///
/// ## Returns
///
/// A new empty `TestDiscovery`.
///
/// ## Example
///
/// ### Start an empty discovery and add a pattern <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/discover/new.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/discover.{add_path, load_suites}
/// import dream_test/reporters/bdd
/// import dream_test/reporters/progress
/// import dream_test/runner.{
///   run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
/// }
/// import dream_test/types.{type RunReport}
///
/// pub fn main() -> RunReport {
///   let suites =
///     discover.new()
///     |> add_path("snippets/unit/**.gleam")
///     |> load_suites()
///
///   runner.new(suites)
///   |> set_progress_reporter(progress.new())
///   |> set_results_reporters([bdd.new()])
///   |> set_exit_on_failure()
///   |> run()
/// }
/// ```
pub fn new() -> TestDiscovery {
  TestDiscovery(patterns: [])
}

/// Add a glob pattern to the discovery set.
///
/// You can call this multiple times to build up a list of globs.
///
/// ## Parameters
///
/// - `discovery`: The current discovery builder
/// - `pattern`: A slash-separated module path glob (the `.gleam` extension is optional)
///
/// ## Returns
///
/// A new `TestDiscovery` with the pattern appended.
///
/// ## Example
///
/// ### Add a pattern to a discovery <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/discover/new.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/discover.{add_path, load_suites}
/// import dream_test/reporters/bdd
/// import dream_test/reporters/progress
/// import dream_test/runner.{
///   run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
/// }
/// import dream_test/types.{type RunReport}
///
/// pub fn main() -> RunReport {
///   let suites =
///     discover.new()
///     |> add_path("snippets/unit/**.gleam")
///     |> load_suites()
///
///   runner.new(suites)
///   |> set_progress_reporter(progress.new())
///   |> set_results_reporters([bdd.new()])
///   |> set_exit_on_failure()
///   |> run()
/// }
/// ```
pub fn add_path(
  discovery discovery: TestDiscovery,
  pattern pattern: String,
) -> TestDiscovery {
  TestDiscovery(patterns: append(discovery.patterns, [pattern]))
}

/// Start discovering tests matching a module path glob pattern.
///
/// The pattern is written using slash-separated module paths and may include
/// `*` / `**` globs. The `.gleam` extension is optional.
///
/// Examples:
/// - `"unit/**_test.gleam"`
/// - `"unit/errors/**_test.gleam"`
/// - `"dream_test/**_test.gleam"`
///
/// ## Parameters
///
/// - `pattern`: A slash-separated module path glob (the `.gleam` extension is optional)
///
/// ## Returns
///
/// A new `TestDiscovery` initialized with the pattern.
///
/// ## Example
///
/// ### Discover the tests of one pattern <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/discover/tests_pattern.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/discover.{load_suites, tests}
/// import dream_test/reporters/bdd
/// import dream_test/reporters/progress
/// import dream_test/runner.{
///   run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
/// }
/// import dream_test/types.{type RunReport}
///
/// pub fn main() -> RunReport {
///   let suites =
///     tests("snippets/unit/**.gleam")
///     |> load_suites()
///
///   runner.new(suites)
///   |> set_progress_reporter(progress.new())
///   |> set_results_reporters([bdd.new()])
///   |> set_exit_on_failure()
///   |> run()
/// }
/// ```
pub fn tests(pattern pattern: String) -> TestDiscovery {
  new() |> add_path(pattern)
}

/// List module names discovered for the configured pattern.
///
/// This returns the discovered module names (as strings) or an aggregated error
/// message if discovery failed. A pattern that matches no test module, and a
/// test module that does not load, are errors (see `load` for the texts).
///
/// ## Parameters
///
/// - `discovery`: The configured discovery builder
///
/// ## Returns
///
/// - `Ok(modules)`: A list of discovered module names
/// - `Error(SearchFailed(reasons))` with every failed search diagnostic
///
/// ## Example
///
/// ### List the discovered modules <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/discover/list_modules.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/discover.{type DiscoveryError, find_modules, tests}
///
/// pub fn main() -> Result(List(String), DiscoveryError) {
///   tests("snippets/unit/**.gleam")
///   |> find_modules()
/// }
/// ```
pub fn find_modules(
  discovery discovery: TestDiscovery,
) -> Result(List(String), DiscoveryError) {
  let #(modules, errors) = find_all_modules(discovery.patterns)
  case errors {
    [] -> Ok(modules)
    _ -> Error(SearchFailed(errors))
  }
}

/// Load discovered suites and return both suites and errors.
///
/// This never panics; discovery errors are returned in `LoadResult.errors`.
/// Each error starts with the pattern or the module name and `: `, then
/// the cause:
///
/// - `<pattern>: no test module matches the pattern` when no test module
///   matches a pattern, so a wrong pattern never gives a run that passes
///   with no tests;
/// - `<pattern>: cannot search for test modules: <class>:<reason>` for a
///   pattern that cannot be searched;
/// - `<module>: cannot load the module: <reason>` for a test module whose
///   beam file does not load;
/// - `<module>: tests() crashed: <class>:<reason>` when `tests()` crashes;
/// - `<module>: tests() did not return a test suite: <value>` when its
///   value is not a test suite.
///
/// ## Parameters
///
/// - `discovery`: The configured discovery builder
///
/// ## Returns
///
/// A `LoadResult` with:
/// - `suites`: successfully loaded `TestSuite` values
/// - `errors`: discovery or load errors (as strings)
///
/// ## Example
///
/// ### Load the suites and the errors <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/discover/load.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/discover.{type LoadResult, load, tests}
///
/// pub fn main() -> LoadResult {
///   tests("snippets/unit/**.gleam")
///   |> load()
/// }
/// ```
pub fn load(discovery discovery: TestDiscovery) -> LoadResult {
  let #(module_names, discover_errors) = find_all_modules(discovery.patterns)
  let LoadResult(suites: suites, errors: load_errors) =
    load_suites_from_modules(module_names, [], [])

  LoadResult(suites: suites, errors: append(discover_errors, load_errors))
}

/// Load discovered suites and return them as a list.
///
/// Any discovery/load errors are converted into failing unit tests tagged with
/// `"discovery-error"`, so missing coverage is visible.
///
/// ## Parameters
///
/// - `discovery`: The configured discovery builder
///
/// ## Returns
///
/// A list of suites. If any errors occurred, an additional failing suite tagged
/// `"discovery-error"` is appended.
///
/// ## Example
///
/// ### Run the discovered suites <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/discover/new.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/discover.{add_path, load_suites}
/// import dream_test/reporters/bdd
/// import dream_test/reporters/progress
/// import dream_test/runner.{
///   run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
/// }
/// import dream_test/types.{type RunReport}
///
/// pub fn main() -> RunReport {
///   let suites =
///     discover.new()
///     |> add_path("snippets/unit/**.gleam")
///     |> load_suites()
///
///   runner.new(suites)
///   |> set_progress_reporter(progress.new())
///   |> set_results_reporters([bdd.new()])
///   |> set_exit_on_failure()
///   |> run()
/// }
/// ```
pub fn load_suites(discovery discovery: TestDiscovery) -> List(TestSuite) {
  let LoadResult(suites: suites, errors: errors) = load(discovery)

  case is_empty(errors) {
    True -> suites
    False -> append(suites, [build_error_suite(errors)])
  }
}

/// Build a single suite from discovered suites.
///
/// Any discovery/load errors are converted into failing unit tests tagged with
/// `"discovery-error"`.
///
/// ## Parameters
///
/// - `discovery`: The configured discovery builder
/// - `suite_name`: Name to use for the outer group in the combined suite
///
/// ## Returns
///
/// A single `TestSuite` containing:
/// - each discovered suite as a group inside it, with its own context and
///   setup, and
/// - any errors as failing tests tagged `"discovery-error"`.
///
/// ## Example
///
/// ### Run the discovered suites as one suite <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/discover/to_suite.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/discover.{load_suite, tests}
/// import dream_test/reporters/bdd
/// import dream_test/reporters/progress
/// import dream_test/runner.{
///   run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
/// }
/// import dream_test/types.{type RunReport}
///
/// pub fn main() -> RunReport {
///   let suite =
///     tests("snippets/unit/**.gleam")
///     |> load_suite("discovered tests")
///
///   runner.new([suite])
///   |> set_progress_reporter(progress.new())
///   |> set_results_reporters([bdd.new()])
///   |> set_exit_on_failure()
///   |> run()
/// }
/// ```
pub fn load_suite(
  discovery discovery: TestDiscovery,
  suite_name suite_name: String,
) -> TestSuite {
  let LoadResult(suites: suites, errors: errors) = load(discovery)
  suite.join(
    name: suite_name,
    suites: append(get_errors_at_top(suite_name, errors), [
      suite.group(name: suite_name, suites: suites),
    ]),
  )
}

/// Join each diagnostic in the order of the discovery paths.
///
/// ## Example
///
/// ### Preserve the cause of a discovery error <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/errors/discovery_error_to_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_errors.{Failed}
/// import dream_test/discover.{SearchFailed, format_discovery_error}
/// import dream_test/errors.{discovery_error_to_error}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("DiscoveryError", [
///     it("preserves SearchFailed as the cause", fn() {
///       // Arrange
///       let cause = SearchFailed(["first", "second"])
///       // Act
///       let mapped = discovery_error_to_error(cause)
///       // Assert
///       mapped
///       |> should
///       |> match_equal(Failed(format_discovery_error(cause), cause))
///       |> require_match("expected Failed with the original SearchFailed cause")
///     }),
///   ])
/// }
/// ```
pub fn format_discovery_error(error: DiscoveryError) -> String {
  join(error.reasons, "; ")
}

/// The load errors as failing tests directly inside the suite `name`, or
/// no suite when there is no error.
fn get_errors_at_top(name: String, errors: List(String)) -> List(TestSuite) {
  case errors {
    [] -> []
    _ -> [
      suite.build_from_tree(Tree(
        initial: Nil,
        name: name,
        tags: [],
        tests: errors_to_nodes(errors, []),
      )),
    ]
  }
}

// ============================================================================
// Internal helpers (no anonymous fns)
// ============================================================================

fn format_beam_glob(pattern: String) -> String {
  // Convert a module-path glob to a beam filename glob:
  // - "/" -> "@"
  // - "**" -> "*" (module names are flat strings with "@" separators)
  // - ".gleam" -> ".beam" (if present)
  // - otherwise append ".beam"
  let normalized = pattern |> trim() |> replace("/", "@")
  let flattened = normalized |> replace("**", "*")

  case ends_with(flattened, ".gleam") {
    True -> set_gleam_extension(flattened)
    False -> require_beam_extension(flattened)
  }
}

fn set_gleam_extension(path: String) -> String {
  path |> replace(".gleam", ".beam")
}

fn require_beam_extension(path: String) -> String {
  case ends_with(path, ".beam") {
    True -> path
    False -> path <> ".beam"
  }
}

fn load_suites_from_modules(
  module_names: List(String),
  suites_rev: List(TestSuite),
  errors_rev: List(String),
) -> LoadResult {
  case module_names {
    [] -> LoadResult(suites: reverse(suites_rev), errors: reverse(errors_rev))

    [module_name, ..rest] ->
      load_suites_from_modules_next(module_name, rest, suites_rev, errors_rev)
  }
}

fn load_suites_from_modules_next(
  module_name: String,
  rest: List(String),
  suites_rev: List(TestSuite),
  errors_rev: List(String),
) -> LoadResult {
  case run_tests(module_name) {
    Ok(suite) ->
      load_suites_from_modules(
        rest,
        [suite.set_source(suite: suite, source: module_name), ..suites_rev],
        errors_rev,
      )
    Error(message) ->
      load_suites_from_modules(rest, suites_rev, [
        format_load_error(module_name, message),
        ..errors_rev
      ])
  }
}

fn format_load_error(module_name: String, message: String) -> String {
  module_name <> ": " <> message
}

fn format_discover_error(pattern: String, message: String) -> String {
  pattern <> ": " <> message
}

fn find_all_modules(patterns: List(String)) -> #(List(String), List(String)) {
  find_all_modules_loop(patterns, [], [], [])
}

fn find_all_modules_loop(
  patterns: List(String),
  seen: List(String),
  reversed: List(String),
  errors_rev: List(String),
) -> #(List(String), List(String)) {
  case patterns {
    [] -> #(reverse(reversed), reverse(errors_rev))
    [pattern, ..rest] ->
      find_all_modules_loop_next(pattern, rest, seen, reversed, errors_rev)
  }
}

fn find_all_modules_loop_next(
  pattern: String,
  rest: List(String),
  seen: List(String),
  reversed: List(String),
  errors_rev: List(String),
) -> #(List(String), List(String)) {
  case find_test_modules(format_beam_glob(pattern)) {
    Ok([]) ->
      find_all_modules_loop(rest, seen, reversed, [
        format_discover_error(pattern, "no test module matches the pattern"),
        ..errors_rev
      ])
    Ok(found) -> add_found_modules(found, rest, seen, reversed, errors_rev)
    Error(message) ->
      find_all_modules_loop(rest, seen, reversed, [
        format_discover_error(pattern, message),
        ..errors_rev
      ])
  }
}

/// Add an error that is not in the list yet. Two patterns can match the
/// same module, and its load error is reported one time, as the module is
/// found one time.
fn add_unique_error(errors_rev: List(String), error: String) -> List(String) {
  case contains(errors_rev, error) {
    True -> errors_rev
    False -> [error, ..errors_rev]
  }
}

/// The error of each found module that does not load.
fn get_unloaded_modules(found: List(Result(String, String))) -> List(String) {
  case found {
    [] -> []
    [Ok(_module_name), ..rest] -> get_unloaded_modules(rest)
    [Error(message), ..rest] -> [message, ..get_unloaded_modules(rest)]
  }
}

fn add_unique_modules(
  modules: List(String),
  seen: List(String),
  reversed: List(String),
) -> #(List(String), List(String)) {
  case modules {
    [] -> #(seen, reversed)
    [m, ..rest] -> add_unique_modules_next(m, rest, seen, reversed)
  }
}

fn add_unique_modules_next(
  module_name: String,
  rest: List(String),
  seen: List(String),
  reversed: List(String),
) -> #(List(String), List(String)) {
  case contains(seen, module_name) {
    True -> add_unique_modules(rest, seen, reversed)
    False ->
      add_unique_modules(rest, [module_name, ..seen], [module_name, ..reversed])
  }
}

fn errors_to_nodes(
  errors: List(String),
  reversed: List(Node(Nil)),
) -> List(Node(Nil)) {
  case errors {
    [] -> reverse(reversed)
    [error, ..rest] -> errors_to_nodes(rest, [error_to_node(error), ..reversed])
  }
}

fn build_error_suite(errors: List(String)) -> TestSuite {
  suite.build_from_tree(Tree(
    initial: Nil,
    name: "Discovery Errors",
    tags: ["discovery-error"],
    tests: errors_to_nodes(errors, []),
  ))
}

fn error_to_node(error: String) -> Node(Nil) {
  Test(
    name: "Discovery Error: " <> error,
    tags: ["discovery-error"],
    kind: Unit,
    run: NoInput(discovery_error_run),
    timeout_ms: None,
    source: None,
  )
}

fn discovery_error_run() -> Result(AssertionResult, String) {
  Ok(discovery_error_assertion())
}

fn discovery_error_assertion() -> AssertionResult {
  AssertionFailed(AssertionFailure(
    operator: "discover",
    message: "Failed to discover/load test modules (see test name for details)",
    payload: None,
  ))
}

// ============================================================================
// FFI
// ============================================================================

@external(erlang, "dream_test_test_discovery_ffi", "discover_test_modules")
fn find_test_modules(
  beam_glob: String,
) -> Result(List(Result(String, String)), String)

@external(erlang, "dream_test_test_discovery_ffi", "call_tests")
fn run_tests(module_name: String) -> Result(TestSuite, String)

fn add_found_modules(
  found,
  rest: List(String),
  seen: List(String),
  reversed: List(String),
  errors_rev: List(String),
) -> #(List(String), List(String)) {
  let #(seen2, acc2) = add_unique_modules(values(found), seen, reversed)
  find_all_modules_loop(
    rest,
    seen2,
    acc2,
    fold(get_unloaded_modules(found), errors_rev, add_unique_error),
  )
}
