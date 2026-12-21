//// Test runner for dream_test.
////
//// This module provides a **pipe-friendly builder API** for running suites and
//// collecting `dream_test/types.TestResult` values.
////
//// ## When should I use this?
////
//// - Always: the runner is how you execute suites built with `dream_test/unit`,
////   `dream_test/unit_context`, or `dream_test/gherkin/feature`.
////
//// ## What does the runner do?
////
//// - Runs the groups one after the other. Only the direct tests of one
////   group run in parallel, at most `max_concurrency` at a time
//// - Sandboxes tests and hooks (timeouts + crash isolation)
//// - Optionally drives an event-based reporter
////
//// ## Example
////
//// ### Run suites with a progress bar and a BDD report <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/runner/module.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/matchers.{match_equal, require_match, should, succeed}
//// import dream_test/parallel.{ParallelConfig}
//// import dream_test/reporters/bdd
//// import dream_test/reporters/progress
//// import dream_test/runner.{
////   add_suites, add_suites_with_config, run, set_exit_on_failure,
////   set_progress_reporter, set_results_reporters,
//// }
//// import dream_test/suite.{type TestSuite}
//// import dream_test/types.{type RunReport}
//// import dream_test/unit.{describe, it}
////
//// pub fn tests() -> TestSuite {
////   describe("Example", [
////     it("works", fn() {
////       // Act
////       let actual_value = 1 + 1
////
////       // Assert
////       actual_value
////       |> should
////       |> match_equal(2)
////       |> require_match("math should work")
////     }),
////   ])
//// }
////
//// pub fn database_tests() -> TestSuite {
////   describe("Database", [
////     it("connects", fn() {
////       // Act
////       let outcome = succeed()
////
////       // Assert
////       Ok(outcome)
////     }),
////   ])
//// }
////
//// pub fn main() -> RunReport {
////   let database_config =
////     ParallelConfig(max_concurrency: 1, default_timeout_ms: 60_000)
////
////   runner.new([])
////   |> add_suites([tests()])
////   |> add_suites_with_config(database_config, [database_tests()])
////   |> set_progress_reporter(progress.new())
////   |> set_results_reporters([bdd.new()])
////   |> set_exit_on_failure()
////   |> run()
//// }
//// ```

import dream_test/coverage.{type CoverageConfig, type CoverageSession}
import dream_test/coverage_reports/report.{type CoverageReport}
import dream_test/parallel.{
  type OuterSetup, type ParallelConfig, type RunTreeParallelWithReporterResult,
  ParallelConfig, SetupRunning,
}
import dream_test/reporters/bdd
import dream_test/reporters/coverage.{
  type RunOutcome, RunOutcome, format_failure,
} as coverage_reporter
import dream_test/reporters/json
import dream_test/reporters/progress.{
  type ProgressEvent, type ProgressReporter, RunFinishedProgress,
  RunStartedProgress, TestFinishedProgress, line,
}
import dream_test/reporters/summary.{type Counts}
import dream_test/reporters/types.{type ResultsReporter, Bdd, Custom, Json} as _
import dream_test/sandbox.{
  type SetupProcess, type SetupProcessResult, SetupProcessCaught,
  SetupProcessExited, SetupProcessLost, SetupProcessReturned,
  SetupProcessTimedOut, format_sandbox_error, run_catching, run_in_setup_process,
  stop_setup_process, validate_setup_process,
}
import dream_test/selection.{
  type OnlyPath, format_selection_error, validate_paths,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{
  type AssertionFailure, type HookFailure, type ReporterCrash, type RunReport,
  type SetupHook, type SuiteInfo, type TeardownHook, type TestResult,
  AfterAllSuitesHook, AfterEachSuiteHook, BeforeAllSuitesHook,
  BeforeEachSuiteHook, Passed, ReporterCrash, SetupFailed, SetupStopped,
  SuiteInfo, TeardownFailed, failed, get_full_name, get_reporter_crashes,
  get_tests, has_failed_without_tests, run_report,
}
import gleam/int.{to_string}
import gleam/io.{print, print_error}
import gleam/list.{append, flat_map, fold, reverse}
import gleam/option.{type Option, None, Some, unwrap}
import gleam/result
import gleam/string.{join, slice, split, trim_start}

/// Lightweight information about a test, used for filtering what runs.
///
/// See `dream_test/types.TestInfo` for fields and details.
pub type TestInfo =
  types.TestInfo

/// Builder for configuring and running suites.
///
/// You typically construct one with `runner.new(...)` and then pipe through
/// configuration helpers like `runner.set_progress_reporter`, `runner.set_results_reporters`,
/// `runner.set_max_concurrency`, etc.
///
/// ## Example
///
/// ### Build and run a runner <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/runner/minimal_test_runner.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/reporters/bdd
/// import dream_test/reporters/progress
/// import dream_test/runner.{
///   run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
/// }
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("Example", [
///     it("works", fn() {
///       // Act
///       let actual_value = 1 + 1
///
///       // Assert
///       actual_value
///       |> should
///       |> match_equal(2)
///       |> require_match("math should work")
///     }),
///   ])
/// }
///
/// pub fn main() {
///   runner.new([tests()])
///   |> set_progress_reporter(progress.new())
///   |> set_results_reporters([bdd.new()])
///   |> set_exit_on_failure()
///   |> run()
/// }
/// ```
pub opaque type RunBuilder {
  RunBuilder(
    suite_runs: List(SuiteRun),
    config: ParallelConfig,
    test_filter: Option(fn(TestInfo) -> Bool),
    arguments: Option(List(String)),
    should_exit_on_failure: Bool,
    no_tests_allowed: Bool,
    progress_reporter: Option(ProgressReporter),
    results_reporters: List(ResultsReporter),
    output: Option(Output),
    coverage: CoverageRequest,
    runner_before_each_test: List(fn(types.TestInfo) -> Result(Nil, String)),
    runner_after_each_test: List(fn(types.TestInfo) -> Result(Nil, String)),
    runner_before_each_suite: List(fn(SuiteInfo) -> Result(Nil, String)),
    runner_after_each_suite: List(fn(SuiteInfo) -> Result(Nil, String)),
    runner_before_all_suites: List(fn(List(SuiteInfo)) -> Result(Nil, String)),
    runner_after_all_suites: List(fn(List(SuiteInfo)) -> Result(Nil, String)),
  )
}

/// A suite of the run, with its config and the tests of it that run.
type SuiteRun {
  SuiteRun(
    suite: TestSuite,
    config_override: Option(ParallelConfig),
    tests: List(types.TestInfo),
  )
}

/// Output sinks used by `runner.run()`.
///
/// Reporters write to `out`. The runner writes three kinds of error to
/// `error`: the `Results reporter failed` error of a
/// `reporter_types.Custom` reporter that crashed, a coverage error, and
/// the error of a `--only` path that selects no test. A test failure is not an error of the runner.
pub type Output {
  /// Route regular reports and runner errors to separate sinks.
  Output(out: fn(String) -> Nil, error: fn(String) -> Nil)
}

/// The test results and the hook failures of the suites that ran so
/// far, in the order of the run.
type Collected {
  Collected(tests: List(TestResult), hook_failures: List(HookFailure))
}

/// A suite-level hook with the input that it gets, so that the setup process
/// process of its scope can run it.
type SuiteHookCall(input) {
  SuiteHookCall(hook: fn(input) -> Result(Nil, String), input: input)
}

/// The setup process of a suite-level scope: all suites, or one suite.
type SuiteSetupProcess(input) =
  SetupProcess(SuiteHookCall(input), Result(Nil, String))

/// The setup hooks of a suite-level scope. `scope` is `[]` for the whole
/// run and `[suite name]` for one suite.
type SuiteSetup(input) {
  SuiteSetup(
    hooks: List(fn(input) -> Result(Nil, String)),
    input: input,
    scope: List(String),
    timeout_ms: Int,
  )
}

/// The teardown hooks of a suite-level scope, the kind of hook that they
/// are in a `TeardownFailed`, and the setup hook of the scope for a
/// `SetupStopped` failure.
type SuiteTeardown(input) {
  SuiteTeardown(
    hooks: List(fn(input) -> Result(Nil, String)),
    input: input,
    scope: List(String),
    timeout_ms: Int,
    hook_kind: TeardownHook,
    setup: SetupHook,
  )
}

/// The setup process of a suite-level scope whose setup hooks returned.
type SuiteScopeSetupProcess(input) {
  /// The setup process was alive at the last check.
  SuiteSetupProcessAlive(setup_process: SuiteSetupProcess(input))
  /// The setup process stopped with `reason`. The suites of the scope that have
  /// not started do not run, and its teardown hooks run in a new setup process.
  /// `not_run` is the full name of each test that it did not run, in the
  /// order of the run.
  SuiteSetupProcessGone(reason: String, not_run: List(List(String)))
}

/// The result of the suite-level setup hooks of a scope, by cause.
type SuiteSetupResult(input) {
  /// Every hook returned `Ok`, or the setup process exited. `setup_process` is
  /// `SuiteSetupProcessGone` when the setup process exited: the setup stopped, so the
  /// tests of the scope are not run, and its teardown hooks run in a new
  /// setup process. `setup_process` is `None` when the scope has no setup hook.
  SuiteSetupRan(setup_process: Option(SuiteScopeSetupProcess(input)))
  /// A hook returned `Error`, crashed inside the hook call, or timed out.
  /// `message` names the scope for a crash or a timeout. `setup_process` is the
  /// setup process when it is still alive.
  SuiteSetupFailed(
    setup_process: Option(SuiteSetupProcess(input)),
    message: String,
  )
}

/// What stays the same while the tests of one suite run.
type SuiteTests {
  SuiteTests(
    suite: TestSuite,
    config: ParallelConfig,
    info: SuiteInfo,
    progress_reporter: Option(ProgressReporter),
    output: Output,
    total: Int,
    completed: Int,
    runner_before_each_test: List(fn(types.TestInfo) -> Result(Nil, String)),
    runner_after_each_test: List(fn(types.TestInfo) -> Result(Nil, String)),
    keep: Option(fn(TestInfo) -> Bool),
  )
}

type CoverageState {
  CoverageOff
  CoverageRunning(session: CoverageSession, config: CoverageConfig)
  CoverageStartFailed(error: coverage.CoverageError)
}

/// How the builder asks for coverage.
type CoverageRequest {
  NoCoverage
  AlwaysCoverage(config: CoverageConfig)
  CoverageFromEnvironment(config: CoverageConfig)
}

/// The environment variable read by `load_coverage_settings`.
const coverage_environment_variable = "DREAM_TEST_COVERAGE"

/// The most characters of a crash reason that the error output shows.
const shown_crash_reason_length = 200

/// Create a new runner builder for a list of suites.
///
/// Every suite has the type `TestSuite`, whatever the context of its tests,
/// so suites from `dream_test/unit`, `dream_test/unit_context` and Gherkin
/// go in one list.
///
/// ## Example
///
/// ### Create a runner for one suite <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/runner/minimal_test_runner.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/reporters/bdd
/// import dream_test/reporters/progress
/// import dream_test/runner.{
///   run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
/// }
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("Example", [
///     it("works", fn() {
///       // Act
///       let actual_value = 1 + 1
///
///       // Assert
///       actual_value
///       |> should
///       |> match_equal(2)
///       |> require_match("math should work")
///     }),
///   ])
/// }
///
/// pub fn main() {
///   runner.new([tests()])
///   |> set_progress_reporter(progress.new())
///   |> set_results_reporters([bdd.new()])
///   |> set_exit_on_failure()
///   |> run()
/// }
/// ```
///
/// ## Parameters
///
/// - `suites`: the test suites you want to run (often just `[tests()]`)
///
/// ## Returns
///
/// A `RunBuilder` you can pipe through configuration helpers and finally
/// `runner.run()`.
pub fn new(suites suites: List(TestSuite)) -> RunBuilder {
  let config = parallel.default_config()
  RunBuilder(
    suite_runs: suites_to_suite_runs_default(suites, []),
    config: config,
    test_filter: None,
    arguments: None,
    should_exit_on_failure: False,
    no_tests_allowed: False,
    progress_reporter: None,
    results_reporters: [],
    output: None,
    coverage: NoCoverage,
    runner_before_each_test: [],
    runner_after_each_test: [],
    runner_before_each_suite: [],
    runner_after_each_suite: [],
    runner_before_all_suites: [],
    runner_after_all_suites: [],
  )
}

/// Append suites to the run, using the builder’s current execution config.
///
/// This is useful when you want to build up your suite list incrementally
/// (especially when some suites need a different execution config).
///
/// Suites added with `add_suites` will run using the runner’s current execution
/// config (configured via `max_concurrency` / `default_timeout_ms`).
///
/// ## Example
///
/// ### Add two suites one after the other <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/runner/add_suites.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/runner.{add_suites, new, run}
/// import dream_test/suite.{type TestSuite}
/// import dream_test/types.{type RunReport}
/// import dream_test/unit.{describe, it}
///
/// pub fn unit_suite() -> TestSuite {
///   describe("Unit", [
///     it("adds", fn() {
///       // Act
///       let outcome = succeed()
///
///       // Assert
///       Ok(outcome)
///     }),
///   ])
/// }
///
/// pub fn integration_suite() -> TestSuite {
///   describe("Integration", [
///     it("connects", fn() {
///       // Act
///       let outcome = succeed()
///
///       // Assert
///       Ok(outcome)
///     }),
///   ])
/// }
///
/// pub fn run_unit_and_integration_suites() -> RunReport {
///   new([])
///   |> add_suites([unit_suite()])
///   |> add_suites([integration_suite()])
///   |> run()
/// }
/// ```
pub fn add_suites(
  builder builder: RunBuilder,
  suites suites: List(TestSuite),
) -> RunBuilder {
  let appended = add_default_suite_runs(builder.suite_runs, suites)
  RunBuilder(..builder, suite_runs: appended)
}

/// Append suites to the run, using an explicit execution config override.
///
/// This lets you run suites with different concurrency/timeout policies in a
/// single runner invocation (for example: DB suites sequential, unit suites
/// parallel).
///
/// The override applies only to the suites added by this call. Reporting, output,
/// filtering, and exit behavior remain global runner settings.
///
/// ## Example
///
/// ### Run the database suite one test at a time <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/runner/add_suites_with_config.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/parallel.{ParallelConfig}
/// import dream_test/runner.{
///   add_suites, add_suites_with_config, new, run, set_default_timeout_ms,
///   set_max_concurrency,
/// }
/// import dream_test/suite.{type TestSuite}
/// import dream_test/types.{type RunReport}
/// import dream_test/unit.{describe, it}
///
/// pub fn unit_suite() -> TestSuite {
///   describe("Unit", [
///     it("adds", fn() {
///       // Act
///       let outcome = succeed()
///
///       // Assert
///       Ok(outcome)
///     }),
///   ])
/// }
///
/// pub fn database_suite() -> TestSuite {
///   describe("Database", [
///     it("connects", fn() {
///       // Act
///       let outcome = succeed()
///
///       // Assert
///       Ok(outcome)
///     }),
///   ])
/// }
///
/// pub fn run_database_suite_alone() -> RunReport {
///   let database_config =
///     ParallelConfig(max_concurrency: 1, default_timeout_ms: 60_000)
///
///   new([])
///   |> add_suites([unit_suite()])
///   |> add_suites_with_config(database_config, [database_suite()])
///   |> set_max_concurrency(50)
///   |> set_default_timeout_ms(5000)
///   |> run()
/// }
/// ```
pub fn add_suites_with_config(
  builder builder: RunBuilder,
  config config: ParallelConfig,
  suites suites: List(TestSuite),
) -> RunBuilder {
  let appended = add_custom_suite_runs(builder.suite_runs, config, suites)
  RunBuilder(..builder, suite_runs: appended)
}

/// Set the maximum number of tests that run at the same time.
///
/// Only the direct tests of one group run in parallel. The groups run one
/// after the other: first the direct tests of a group, then each child
/// group in the written order. The suites also run one after the other.
///
/// - `1` runs one test at a time.
/// - A higher value lets more direct tests of one group run at the same
///   time.
/// - A value below 1 counts as 1.
///
/// ## Example
///
/// ### Run the tests one at a time <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/runner/sequential_execution.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/reporters/bdd
/// import dream_test/reporters/progress
/// import dream_test/runner.{
///   run, set_default_timeout_ms, set_exit_on_failure, set_max_concurrency,
///   set_progress_reporter, set_results_reporters,
/// }
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("Sequential tests", [
///     it("first test", fn() {
///       // When tests share external resources, run them sequentially
///
///       // Act
///       let actual_value = 1 + 1
///
///       // Assert
///       actual_value
///       |> should
///       |> match_equal(2)
///       |> require_match("Math works")
///     }),
///     it("second test", fn() {
///       // Act
///       let actual_value = 2 + 2
///
///       // Assert
///       actual_value
///       |> should
///       |> match_equal(4)
///       |> require_match("Math still works")
///     }),
///   ])
/// }
///
/// pub fn main() {
///   // Sequential execution for tests with shared state
///   runner.new([tests()])
///   |> set_max_concurrency(1)
///   |> set_default_timeout_ms(30_000)
///   |> set_progress_reporter(progress.new())
///   |> set_results_reporters([bdd.new()])
///   |> set_exit_on_failure()
///   |> run()
/// }
/// ```
///
/// ## Parameters
///
/// - `builder`: the runner builder you’re configuring
/// - `max`: the most direct tests of one group that run at the same time
///   (use `1` to run one test at a time)
///
/// ## Returns
///
/// The updated `RunBuilder`.
pub fn set_max_concurrency(
  builder builder: RunBuilder,
  max max: Int,
) -> RunBuilder {
  let ParallelConfig(max_concurrency: _, default_timeout_ms: timeout) =
    builder.config
  RunBuilder(
    ..builder,
    config: ParallelConfig(max_concurrency: max, default_timeout_ms: timeout),
  )
}

/// Set the default timeout (milliseconds) applied to tests without an explicit timeout.
///
/// The timeout counts from the start of the test body. A body that runs
/// longer is killed and reported as `TimedOut`, in parallel and in
/// sequential runs. Each hook gets the same timeout on its own.
///
/// ## Example
///
/// ### Set the concurrency and the timeout <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/runner/runner_config.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/reporters/bdd
/// import dream_test/reporters/progress
/// import dream_test/runner.{
///   run, set_default_timeout_ms, set_exit_on_failure, set_max_concurrency,
///   set_progress_reporter, set_results_reporters,
/// }
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("Runner config demo", [
///     it("runs with custom config", fn() {
///       // Act
///       let actual_value = 1 + 1
///
///       // Assert
///       actual_value
///       |> should
///       |> match_equal(2)
///       |> require_match("Math works")
///     }),
///   ])
/// }
///
/// pub fn main() {
///   runner.new([tests()])
///   |> set_max_concurrency(8)
///   |> set_default_timeout_ms(10_000)
///   |> set_progress_reporter(progress.new())
///   |> set_results_reporters([bdd.new()])
///   |> set_exit_on_failure()
///   |> run()
/// }
/// ```
///
/// ## Parameters
///
/// - `builder`: the runner builder you’re configuring
/// - `timeout_ms`: timeout in milliseconds applied to tests without an explicit timeout
///   and to each hook. Give a value of at least 1. With 0, the tests and
///   hooks get no time, so they almost always time out, and the result is
///   not dependable. A value below 0 almost always stops the run with the
///   Erlang error `timeout_value` when the run waits for a hook in a setup
///   process, for example a `before_all` hook.
///
/// ## Returns
///
/// The updated `RunBuilder`.
pub fn set_default_timeout_ms(
  builder builder: RunBuilder,
  timeout_ms timeout_ms: Int,
) -> RunBuilder {
  let ParallelConfig(max_concurrency: max, default_timeout_ms: _) =
    builder.config
  RunBuilder(
    ..builder,
    config: ParallelConfig(max_concurrency: max, default_timeout_ms: timeout_ms),
  )
}

/// Exit the BEAM with status 1 if the run fails.
///
/// The run fails in five cases (see "Step 6: Decide the exit status" in
/// `docs/guides/runner-and-execution.md`):
///
/// 1. A test is `Failed`, `TimedOut` or `SetupFailed`.
/// 2. A teardown hook failed, also when every test passed.
/// 3. A setup stopped (`types.SetupStopped`).
/// 4. The `render` function of a `reporter_types.Custom` reporter crashed.
/// 5. Coverage failed.
///
/// `types.failed` is `True` in the first four cases.
///
/// Useful for CI pipelines.
///
/// When the run fails, `runner.run` first writes all its output, the
/// reports and the coverage files. Then it ends the program with exit
/// status 1 and does not return, so no code after `runner.run` runs. A
/// second `runner.run` in the same `main` does not start. This is the same
/// on every Gleam version, for `gleam test` and for `gleam run`.
///
/// To end the program, `runner.run` asks the BEAM to stop with status 1
/// (`init:stop(1)`) and waits until the BEAM stops. The BEAM shuts down
/// cleanly: the output is written, and applications stop.
///
/// When the run passes, `runner.run` returns the report.
///
/// ## Example
///
/// ### Exit with status 1 when the run fails <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/runner/minimal_test_runner.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/reporters/bdd
/// import dream_test/reporters/progress
/// import dream_test/runner.{
///   run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
/// }
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("Example", [
///     it("works", fn() {
///       // Act
///       let actual_value = 1 + 1
///
///       // Assert
///       actual_value
///       |> should
///       |> match_equal(2)
///       |> require_match("math should work")
///     }),
///   ])
/// }
///
/// pub fn main() {
///   runner.new([tests()])
///   |> set_progress_reporter(progress.new())
///   |> set_results_reporters([bdd.new()])
///   |> set_exit_on_failure()
///   |> run()
/// }
/// ```
///
/// ## Parameters
///
/// - `builder`: the runner builder you’re configuring
///
/// ## Returns
///
/// The updated `RunBuilder`.
pub fn set_exit_on_failure(builder builder: RunBuilder) -> RunBuilder {
  RunBuilder(..builder, should_exit_on_failure: True)
}

/// Allow a run that runs no test.
///
/// By default, a run that runs no test fails: a filter that keeps no
/// test, or `runner.new([])`. The BDD and Gherkin reporters then write a
/// `No tests ran` line after the summary line, `types.failed` is `True`
/// for the report, and with `set_exit_on_failure` the program ends with exit
/// status 1. A test that is skipped or pending is a test that ran.
///
/// With `allow_no_tests`, a run with no test passes: the reporters write
/// no `No tests ran` line, and the exit status is 0. Use it when a run is
/// empty on purpose, for example a filter that a CI job sets and that can
/// select nothing.
///
/// ## Example
///
/// ### Allow a filter that can select nothing <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/runner/allow_no_tests.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/reporters/bdd
/// import dream_test/runner.{
///   type TestInfo, run, set_allow_no_tests, set_exit_on_failure,
///   set_results_reporters, set_test_filter,
/// }
/// import dream_test/types.{type RunReport}
/// import dream_test/unit.{describe, it}
/// import gleam/list.{contains}
///
/// pub fn only_migrations(info: TestInfo) -> Bool {
///   contains(info.tags, "migration")
/// }
///
/// pub fn main() -> RunReport {
///   runner.new([
///     describe("Cart", [
///       it("starts empty", fn() {
///         // Act
///         let outcome = succeed()
///
///         // Assert
///         Ok(outcome)
///       }),
///     ]),
///   ])
///   |> set_test_filter(only_migrations)
///   |> set_results_reporters([bdd.new()])
///   |> set_allow_no_tests()
///   |> set_exit_on_failure()
///   |> run()
/// }
/// ```
///
/// ## Parameters
///
/// - `builder`: the runner builder you’re configuring
///
/// ## Returns
///
/// The updated `RunBuilder`.
pub fn set_allow_no_tests(builder builder: RunBuilder) -> RunBuilder {
  RunBuilder(..builder, no_tests_allowed: True)
}

/// Attach a progress reporter (live output during the run).
///
/// This reporter is driven by `TestFinished` events in completion order.
/// It is intended for a single in-place progress bar UI.
///
/// ## Example
///
/// ### Attach a progress bar to the run <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/runner/progress_reporter.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/reporters/progress
/// import dream_test/runner.{run, set_progress_reporter}
/// import dream_test/types.{type RunReport}
/// import dream_test/unit.{describe, it}
///
/// pub fn main() -> RunReport {
///   runner.new([
///     describe("Cart", [
///       it("starts empty", fn() {
///         // Act
///         let outcome = succeed()
///
///         // Assert
///         Ok(outcome)
///       }),
///     ]),
///   ])
///   |> set_progress_reporter(progress.new())
///   |> run()
/// }
/// ```
pub fn set_progress_reporter(
  builder builder: RunBuilder,
  reporter reporter: ProgressReporter,
) -> RunBuilder {
  RunBuilder(..builder, progress_reporter: Some(reporter))
}

/// Attach results reporters (printed at the end, in the order provided).
///
/// Each results reporter gets the run report once, after the run ends. Its
/// tests are in traversal order, so the output is the same under parallel
/// execution.
///
/// ## Example
///
/// ### Print two reports at the end of the run <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/runner/results_reporters.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/reporters/bdd.{set_summary_only}
/// import dream_test/runner.{run, set_results_reporters}
/// import dream_test/types.{type RunReport}
/// import dream_test/unit.{describe, it}
///
/// pub fn main() -> RunReport {
///   runner.new([
///     describe("Cart", [
///       it("starts empty", fn() {
///         // Act
///         let outcome = succeed()
///
///         // Assert
///         Ok(outcome)
///       }),
///     ]),
///   ])
///   |> set_results_reporters([bdd.new(), bdd.new() |> set_summary_only()])
///   |> run()
/// }
/// ```
pub fn set_results_reporters(
  builder builder: RunBuilder,
  reporters reporters: List(ResultsReporter),
) -> RunBuilder {
  RunBuilder(..builder, results_reporters: reporters)
}

/// Configure output sinks for `runner.run()`.
///
/// This is how you route reporter output (stdout vs stderr, capturing output in
/// tests, etc).
///
/// ## Example
///
/// ### Send the output to stdout and stderr <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/runner/output.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/runner.{Output, new, output, run}
/// import dream_test/suite.{type TestSuite}
/// import dream_test/types.{type RunReport}
/// import dream_test/unit.{describe, it}
/// import gleam/io.{print, print_error}
///
/// pub fn tests() -> TestSuite {
///   describe("Example", [
///     it("works", fn() {
///       // Act
///       let outcome = succeed()
///
///       // Assert
///       Ok(outcome)
///     }),
///   ])
/// }
///
/// pub fn main() -> RunReport {
///   new([tests()])
///   |> output(Output(out: print, error: print_error))
///   |> run()
/// }
/// ```
pub fn output(
  builder builder: RunBuilder,
  output output: Output,
) -> RunBuilder {
  RunBuilder(..builder, output: Some(output))
}

/// Measure line coverage of the project's own `src` modules during the run.
///
/// Before any test runs, the runner gives every module built from the source
/// directory the native line counters of the BEAM (Erlang/OTP 27 or later
/// with the JIT). After the results reporters,
/// it prints a coverage table and writes an LCOV file. See
/// `dream_test/coverage` for the settings.
///
/// A coverage error (for example, a module without debug information) is
/// written to the error output. With `set_exit_on_failure`, it also makes the run
/// exit with status 1, so a broken coverage setup does not pass silently.
///
/// ## Example
///
/// ### Measure coverage in every run <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/runner/coverage.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage
/// import dream_test/matchers.{succeed}
/// import dream_test/reporters/bdd
/// import dream_test/runner.{run, set_exit_on_failure, set_results_reporters}
/// import dream_test/suite.{type TestSuite}
/// import dream_test/types.{type RunReport}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() -> TestSuite {
///   describe("Example", [
///     it("works", fn() {
///       // Act
///       let outcome = succeed()
///
///       // Assert
///       Ok(outcome)
///     }),
///   ])
/// }
///
/// pub fn main() -> RunReport {
///   runner.new([tests()])
///   |> set_results_reporters([bdd.new()])
///   |> runner.coverage(coverage.new())
///   |> set_exit_on_failure()
///   |> run()
/// }
/// ```
pub fn coverage(
  builder builder: RunBuilder,
  config config: CoverageConfig,
) -> RunBuilder {
  RunBuilder(..builder, coverage: AlwaysCoverage(config))
}

/// Measure line coverage only when the `DREAM_TEST_COVERAGE` environment
/// variable turns it on.
///
/// Use this to measure coverage in some runs (for example in CI) without a
/// change to your test `main`. The runner reads the variable when
/// `runner.run` starts:
///
/// | `DREAM_TEST_COVERAGE` | Result                         |
/// |-----------------------|--------------------------------|
/// | `1` or `true`         | coverage runs with `config`    |
/// | `0` or `false`        | no coverage                    |
/// | not set               | no coverage                    |
/// | any other value       | coverage error                 |
///
/// The values are exact and lowercase. Any other value, an empty value
/// included, is a coverage error (`coverage.InvalidEnvironmentValue`), so a
/// mistyped value does not turn coverage off silently. The error is written
/// to the error output, and with `set_exit_on_failure` the run exits with
/// status 1.
///
/// This call and `runner.coverage` set the same option, so the last call
/// wins.
///
/// ## Parameters
///
/// - `builder`: the run to configure
/// - `config`: the coverage settings to use when the variable turns
///   coverage on
///
/// ## Returns
///
/// The builder with coverage that depends on the environment.
///
/// ## Example
///
/// ### Measure coverage when the environment asks for it <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/runner/coverage_from_environment.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage
/// import dream_test/matchers.{succeed}
/// import dream_test/reporters/bdd
/// import dream_test/runner.{
///   load_coverage_settings, run, set_exit_on_failure, set_results_reporters,
/// }
/// import dream_test/suite.{type TestSuite}
/// import dream_test/types.{type RunReport}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() -> TestSuite {
///   describe("Example", [
///     it("works", fn() {
///       // Act
///       let outcome = succeed()
///
///       // Assert
///       Ok(outcome)
///     }),
///   ])
/// }
///
/// pub fn main() -> RunReport {
///   runner.new([tests()])
///   |> set_results_reporters([bdd.new()])
///   |> load_coverage_settings(coverage.new())
///   |> set_exit_on_failure()
///   |> run()
/// }
/// ```
///
/// Then, in CI, set `DREAM_TEST_COVERAGE: "1"` in the `env` of the step
/// that runs `gleam test`. A local `gleam test` runs without coverage, and
/// `DREAM_TEST_COVERAGE=1 gleam test` runs with it.
pub fn load_coverage_settings(
  builder builder: RunBuilder,
  config config: CoverageConfig,
) -> RunBuilder {
  RunBuilder(..builder, coverage: CoverageFromEnvironment(config))
}

/// Drop the normal output of the run, but keep the errors.
///
/// A silent run writes nothing to the standard output: no progress, no
/// results reports and no coverage report. `runner.run()` still returns the
/// report.
///
/// A silent run still writes three kinds of error to the standard error
/// stream:
///
/// - the error of a `--only` path that selects no test
/// - the `Results reporter failed` error of a `reporter_types.Custom`
///   reporter that crashed
/// - a coverage error, for example a total below
///   `coverage.set_minimum_percent`, or coverage that did not complete
///
/// ## Example
///
/// ### Run without output <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/runner/silent.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/reporters/bdd
/// import dream_test/reporters/progress
/// import dream_test/runner.{
///   run, set_progress_reporter, set_results_reporters, silent,
/// }
/// import dream_test/types.{type RunReport}
/// import dream_test/unit.{describe, it}
///
/// pub fn main() -> RunReport {
///   runner.new([
///     describe("Cart", [
///       it("starts empty", fn() {
///         // Act
///         let outcome = succeed()
///
///         // Assert
///         Ok(outcome)
///       }),
///     ]),
///   ])
///   |> set_progress_reporter(progress.new())
///   |> set_results_reporters([bdd.new()])
///   |> silent()
///   |> run()
/// }
/// ```
pub fn silent(builder builder: RunBuilder) -> RunBuilder {
  RunBuilder(..builder, output: Some(silent_output()))
}

/// Filter which tests are executed.
///
/// The predicate receives `TestInfo`: the test `name`, the names of its
/// `groups` from the outermost group, its `tags`, its `kind` and its
/// `source`. Tags include inherited group tags.
///
/// Groups with no selected tests in their entire subtree are skipped entirely,
/// including hooks.
///
/// ## Example
///
/// ### Run only the smoke tests <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/runner/filter_tests.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should, succeed}
/// import dream_test/reporters/bdd
/// import dream_test/reporters/progress
/// import dream_test/runner.{
///   type TestInfo, run, set_exit_on_failure, set_progress_reporter,
///   set_results_reporters, set_test_filter,
/// }
/// import dream_test/unit.{describe, it, with_tags}
/// import gleam/list.{contains}
///
/// pub fn tests() {
///   describe("Filtering tests", [
///     it("smoke", fn() {
///       // Act
///       let actual_value = 1 + 1
///
///       // Assert
///       actual_value
///       |> should
///       |> match_equal(2)
///       |> require_match("math should work")
///     })
///       |> with_tags(["smoke"]),
///     it("slow", fn() {
///       // Act
///       let outcome = succeed()
///
///       // Assert
///       Ok(outcome)
///     })
///       |> with_tags(["slow"]),
///   ])
/// }
///
/// pub fn only_smoke(info: TestInfo) -> Bool {
///   contains(info.tags, "smoke")
/// }
///
/// pub fn main() {
///   runner.new([tests()])
///   |> set_test_filter(only_smoke)
///   |> set_progress_reporter(progress.new())
///   |> set_results_reporters([bdd.new()])
///   |> set_exit_on_failure()
///   |> run()
/// }
/// ```
///
/// ## Parameters
///
/// - `builder`: the runner builder you’re configuring
/// - `predicate`: function that decides whether a test should run
///
/// ## Returns
///
/// The updated `RunBuilder`.
pub fn set_test_filter(
  builder builder: RunBuilder,
  predicate predicate: fn(TestInfo) -> Bool,
) -> RunBuilder {
  RunBuilder(..builder, test_filter: Some(predicate))
}

/// Use these arguments for test selection instead of the command line of the BEAM.
///
/// An embedded runner can accept a selection from its host, even if the
/// host owns the command line or is itself running inside a test. Pass an
/// empty list to run the whole suite without inheriting a selection.
///
/// ## Example
///
/// ### Check arguments from the host <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/runner/set_arguments.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should, succeed}
/// import dream_test/runner.{new, run, set_arguments, silent}
/// import dream_test/types.{get_tests}
/// import dream_test/unit.{describe, it}
/// import gleam/list.{length}
///
/// pub fn tests() {
///   describe("Host arguments", [
///     it("selects one nested test", fn() {
///       // Arrange
///       let checks = describe("Shop", [it("add", pass), it("remove", pass)])
///       // Act
///       let actual =
///         new([checks])
///         |> set_arguments(["--only", "Shop/add"])
///         |> silent
///         |> run
///         |> get_tests
///         |> length
///       // Assert
///       actual
///       |> should
///       |> match_equal(1)
///       |> require_match("selects one nested test")
///     }),
///   ])
/// }
///
/// fn pass() {
///   // Act
///   let outcome = succeed()
///   // Assert
///   Ok(outcome)
/// }
/// ```
pub fn set_arguments(
  builder builder: RunBuilder,
  arguments arguments: List(String),
) -> RunBuilder {
  RunBuilder(..builder, arguments: Some(arguments))
}

/// Register a runner-level hook that runs before each test.
///
/// The hook receives `types.TestInfo`. It runs in the process of the test,
/// before the `before_each` hooks, with the default timeout.
/// If it returns `Error("...")`, times out or crashes, the test is marked
/// `SetupFailed` and the test body does not run.
///
/// ## Example
///
/// ### Log the name of each test before it runs <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/runner/before_each_test.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/runner.{add_before_each_test, new, run}
/// import dream_test/suite.{type TestSuite}
/// import dream_test/types.{type RunReport, type TestInfo, get_full_name}
/// import dream_test/unit.{describe, it}
/// import gleam/io.{println}
/// import gleam/string.{join}
///
/// pub fn tests() -> TestSuite {
///   describe("Example", [
///     it("works", fn() {
///       // Act
///       let outcome = succeed()
///
///       // Assert
///       Ok(outcome)
///     }),
///   ])
/// }
///
/// pub fn log_test(info: TestInfo) -> Result(Nil, String) {
///   let name = join(get_full_name(info.groups, info.name), " > ")
///   println("starting " <> name)
///   Ok(Nil)
/// }
///
/// pub fn main() -> RunReport {
///   new([tests()])
///   |> add_before_each_test(log_test)
///   |> run()
/// }
/// ```
pub fn add_before_each_test(
  builder builder: RunBuilder,
  hook hook: fn(types.TestInfo) -> Result(Nil, String),
) -> RunBuilder {
  RunBuilder(
    ..builder,
    runner_before_each_test: append(builder.runner_before_each_test, [hook]),
  )
}

/// Register a runner-level hook that runs after each test.
///
/// The hook receives `types.TestInfo`. It runs in the process of the test,
/// after the body and the `after_each` hooks, with the default timeout. If
/// the body timed out or the test process stopped, it runs in a new process.
/// Every `after_each_test` hook
/// runs, also after one fails. If it returns `Error("...")` or crashes, the
/// status of the test does not change: the run report gets a
/// `types.TeardownFailed` with hook `AfterEachTestHook`, and the run fails.
///
/// ## Example
///
/// ### Log each test after it runs <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/runner/after_each_test.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/runner.{add_after_each_test, new, run}
/// import dream_test/types.{type RunReport, type TestInfo}
/// import dream_test/unit.{describe, it}
/// import gleam/io.{println}
///
/// pub fn main() -> RunReport {
///   new([
///     describe("Cart", [
///       it("starts empty", fn() {
///         // Act
///         let outcome = succeed()
///
///         // Assert
///         Ok(outcome)
///       }),
///     ]),
///   ])
///   |> add_after_each_test(log_finished_test)
///   |> run()
/// }
///
/// fn log_finished_test(info: TestInfo) -> Result(Nil, String) {
///   println("finished " <> info.name)
///   Ok(Nil)
/// }
/// ```
pub fn add_after_each_test(
  builder builder: RunBuilder,
  hook hook: fn(types.TestInfo) -> Result(Nil, String),
) -> RunBuilder {
  RunBuilder(
    ..builder,
    runner_after_each_test: append(builder.runner_after_each_test, [hook]),
  )
}

/// Register a runner-level hook that runs before each suite.
///
/// The hook receives `types.SuiteInfo` for the suite about to run. It runs
/// in the setup process of the suite, so a resource that it starts lives
/// until the `after_each_suite` hooks of the suite end. It gets the default
/// timeout of the suite.
/// If it returns `Error("...")`, times out or crashes, all tests in that suite are
/// marked `SetupFailed`, the suite does not run, and `after_each_suite`
/// still runs.
///
/// The hook does not run for a suite that has no test after filtering.
///
/// ## Example
///
/// ### Log each suite before it runs <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/runner/before_each_suite.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/runner.{add_before_each_suite, new, run}
/// import dream_test/types.{type RunReport, type SuiteInfo}
/// import dream_test/unit.{describe, it}
/// import gleam/io.{println}
///
/// pub fn main() -> RunReport {
///   new([
///     describe("Cart", [
///       it("starts empty", fn() {
///         // Act
///         let outcome = succeed()
///
///         // Assert
///         Ok(outcome)
///       }),
///     ]),
///   ])
///   |> add_before_each_suite(log_suite_start)
///   |> run()
/// }
///
/// fn log_suite_start(info: SuiteInfo) -> Result(Nil, String) {
///   println("starting suite " <> info.name)
///   Ok(Nil)
/// }
/// ```
pub fn add_before_each_suite(
  builder builder: RunBuilder,
  hook hook: fn(SuiteInfo) -> Result(Nil, String),
) -> RunBuilder {
  RunBuilder(
    ..builder,
    runner_before_each_suite: append(builder.runner_before_each_suite, [
      hook,
    ]),
  )
}

/// Register a runner-level hook that runs after each suite.
///
/// The hook receives `types.SuiteInfo` for the suite that just ran. It runs
/// in the setup process of the suite, with the default timeout of the
/// suite. Every `after_each_suite` hook runs, also after one fails. If it
/// returns `Error("...")`, times out or crashes, the
/// run report gets a `types.TeardownFailed` with hook `AfterEachSuiteHook`
/// and the suite name in `path`, and the run fails.
///
/// The hook does not run for a suite that has no test after filtering.
///
/// ## Example
///
/// ### Log each suite after it runs <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/runner/after_each_suite.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/runner.{add_after_each_suite, new, run}
/// import dream_test/types.{type RunReport, type SuiteInfo}
/// import dream_test/unit.{describe, it}
/// import gleam/io.{println}
///
/// pub fn main() -> RunReport {
///   new([
///     describe("Cart", [
///       it("starts empty", fn() {
///         // Act
///         let outcome = succeed()
///
///         // Assert
///         Ok(outcome)
///       }),
///     ]),
///   ])
///   |> add_after_each_suite(log_suite_end)
///   |> run()
/// }
///
/// fn log_suite_end(info: SuiteInfo) -> Result(Nil, String) {
///   println("finished suite " <> info.name)
///   Ok(Nil)
/// }
/// ```
pub fn add_after_each_suite(
  builder builder: RunBuilder,
  hook hook: fn(SuiteInfo) -> Result(Nil, String),
) -> RunBuilder {
  RunBuilder(
    ..builder,
    runner_after_each_suite: append(builder.runner_after_each_suite, [hook]),
  )
}

/// Register a runner-level hook that runs before all suites.
///
/// The hook receives the full list of `SuiteInfo` after filtering. It runs
/// in the setup process of the run, so a resource that it starts (for
/// example a pool that links to the caller) lives until `after_all_suites`
/// stops it. It gets the default timeout.
/// If it returns `Error("...")`, times out or crashes, all selected tests are marked
/// `SetupFailed`, no suite runs, and `after_all_suites` still runs.
///
/// The hook does not run when the run has no test after filtering.
///
/// ## Example
///
/// ### Count the suites before the run <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/runner/before_all_suites.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/runner.{add_before_all_suites, new, run}
/// import dream_test/types.{type RunReport, type SuiteInfo}
/// import dream_test/unit.{describe, it}
/// import gleam/int.{to_string}
/// import gleam/io.{println}
/// import gleam/list.{length}
///
/// pub fn main() -> RunReport {
///   new([
///     describe("Cart", [
///       it("starts empty", fn() {
///         // Act
///         let outcome = succeed()
///
///         // Assert
///         Ok(outcome)
///       }),
///     ]),
///     describe("Orders", [
///       it("lists no orders", fn() {
///         // Act
///         let outcome = succeed()
///
///         // Assert
///         Ok(outcome)
///       }),
///     ]),
///   ])
///   |> add_before_all_suites(log_suite_count)
///   |> run()
/// }
///
/// fn log_suite_count(suites: List(SuiteInfo)) -> Result(Nil, String) {
///   println("running " <> to_string(length(suites)) <> " suites")
///   Ok(Nil)
/// }
/// ```
pub fn add_before_all_suites(
  builder builder: RunBuilder,
  hook hook: fn(List(SuiteInfo)) -> Result(Nil, String),
) -> RunBuilder {
  RunBuilder(
    ..builder,
    runner_before_all_suites: append(builder.runner_before_all_suites, [
      hook,
    ]),
  )
}

/// Register a runner-level hook that runs after all suites.
///
/// The hook receives the full list of `SuiteInfo` after filtering. It runs
/// in the setup process of the run, with the default timeout. Every
/// `after_all_suites` hook runs, also after one fails. If it returns
/// `Error("...")`, times out or crashes, the
/// run report gets a `types.TeardownFailed` with hook `AfterAllSuitesHook`
/// and `path: []`, and the run fails.
///
/// The hook does not run when the run has no test after filtering.
///
/// ## Example
///
/// ### Count the suites after the run <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/runner/after_all_suites.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{succeed}
/// import dream_test/runner.{add_after_all_suites, new, run}
/// import dream_test/types.{type RunReport, type SuiteInfo}
/// import dream_test/unit.{describe, it}
/// import gleam/int.{to_string}
/// import gleam/io.{println}
/// import gleam/list.{length}
///
/// pub fn main() -> RunReport {
///   new([
///     describe("Cart", [
///       it("starts empty", fn() {
///         // Act
///         let outcome = succeed()
///
///         // Assert
///         Ok(outcome)
///       }),
///     ]),
///     describe("Orders", [
///       it("lists no orders", fn() {
///         // Act
///         let outcome = succeed()
///
///         // Assert
///         Ok(outcome)
///       }),
///     ]),
///   ])
///   |> add_after_all_suites(log_suites_run)
///   |> run()
/// }
///
/// fn log_suites_run(suites: List(SuiteInfo)) -> Result(Nil, String) {
///   println("ran " <> to_string(length(suites)) <> " suites")
///   Ok(Nil)
/// }
/// ```
pub fn add_after_all_suites(
  builder builder: RunBuilder,
  hook hook: fn(List(SuiteInfo)) -> Result(Nil, String),
) -> RunBuilder {
  RunBuilder(
    ..builder,
    runner_after_all_suites: append(builder.runner_after_all_suites, [hook]),
  )
}

/// Run all suites and return a `types.RunReport`.
///
/// If a progress reporter is attached, the runner will emit progress output during
/// the run. Results reporters print at the end of the run.
///
/// With `set_exit_on_failure`, a failed run does not return: it writes all its
/// output and then ends the program with exit status 1.
///
/// The runner reads `--only "<path>"` from the command line:
/// `gleam test -- --only "Suite/group/test"` runs only that test, and the
/// path of a group or a suite runs all the tests in it. `--only` can come
/// more than one time, and a test must also pass `set_test_filter`. A path
/// that selects no test, or a wrong `--only`, writes an error to the error
/// output and ends the program with exit status 1 before any test runs.
/// Only the outermost run reads the command line.
///
/// A run that runs no test fails: a filter that keeps no test, or no
/// suites. The BDD and Gherkin reporters write a `No tests ran` line after
/// the summary line. Use `allow_no_tests` when a run can be empty on
/// purpose.
///
/// If the `render` function of a `reporter_types.Custom` reporter crashes,
/// the runner writes a `Results reporter failed` error to the error output
/// and goes on with the next reporter and with coverage. The error names
/// the position of the reporter in the list of `results_reporters`. The
/// first reporter is at position 1, and every reporter in the list counts.
/// The returned report has the crash (see `types.get_reporter_crashes`),
/// so `types.failed` is `True` for it. The reporters themselves get the
/// report without the crashes. With `set_exit_on_failure`, the crash
/// also ends the program with exit status 1.
///
/// ## Example
///
/// ### Run the suites and report the results <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/runner/minimal_test_runner.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/reporters/bdd
/// import dream_test/reporters/progress
/// import dream_test/runner.{
///   run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
/// }
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("Example", [
///     it("works", fn() {
///       // Act
///       let actual_value = 1 + 1
///
///       // Assert
///       actual_value
///       |> should
///       |> match_equal(2)
///       |> require_match("math should work")
///     }),
///   ])
/// }
///
/// pub fn main() {
///   runner.new([tests()])
///   |> set_progress_reporter(progress.new())
///   |> set_results_reporters([bdd.new()])
///   |> set_exit_on_failure()
///   |> run()
/// }
/// ```
///
/// ## Parameters
///
/// - `builder`: the fully configured runner builder
///
/// ## Returns
///
/// A `types.RunReport`: the `TestResult` of each test, in deterministic
/// order, and the teardown hooks that failed. Read it with
/// `types.get_tests` and `types.get_hook_failures`, and check it
/// with `types.failed`. With `set_exit_on_failure`, the BEAM stops with status 1
/// when `types.failed(report)` is `True` (a run with no test, without
/// `allow_no_tests`, is one), when a `reporter_types.Custom`
/// reporter crashes, or when coverage fails (a total or a file below a
/// minimum, or coverage that did not complete).
pub fn run(builder builder: RunBuilder) -> RunReport {
  let outermost = has_command_line(builder.arguments)
  let checked =
    validate_paths(
      run_arguments(builder.arguments, outermost),
      get_all_test_names(builder.suite_runs),
    )
  run_or_stop(
    builder,
    outermost,
    result.map_error(checked, format_selection_error),
  )
}

/// Run the selected tests, or, for a wrong `--only`, write the error and
/// end the program with exit status 1 before any test or hook runs.
fn run_or_stop(
  builder: RunBuilder,
  outermost: Bool,
  checked: Result(List(OnlyPath), String),
) -> RunReport {
  case checked {
    Ok(paths) -> {
      let report = run_selected(builder, paths)
      handle_outermost_run(outermost)
      report
    }
    Error(text) -> {
      let Output(error: write_error, ..) = run_output(builder)
      write_error(text)
      handle_outermost_run(outermost)
      stop_program_in_run(1)
    }
  }
}

/// Whether this run reads the command line of the BEAM: only when no
/// arguments were given to the builder, and no other run is in progress.
/// A run inside a test of another run does not read it.
fn has_command_line(arguments: Option(List(String))) -> Bool {
  case arguments {
    Some(_) -> False
    None -> start_outermost_run()
  }
}

/// The arguments of the run: the given ones, the command line of the BEAM
/// for the outermost run, or none.
fn run_arguments(
  arguments: Option(List(String)),
  outermost: Bool,
) -> List(String) {
  case arguments, outermost {
    Some(given), _ -> given
    None, True -> command_line_arguments()
    None, False -> []
  }
}

/// The names of each test of the suite runs, before any filter.
fn get_all_test_names(suite_runs: List(SuiteRun)) -> List(List(String)) {
  flat_map(suite_runs, get_suite_run_test_names)
}

fn get_suite_run_test_names(suite_run: SuiteRun) -> List(List(String)) {
  list.map(suite_run.tests, get_test_info_names)
}

fn get_test_info_names(info: TestInfo) -> List(String) {
  get_full_name(info.groups, info.name)
}

/// The filter of the run: the filter of `set_test_filter`, and the `--only`
/// paths when there are any. A test runs only when both keep it.
fn get_selection_filter(
  filter: Option(fn(TestInfo) -> Bool),
  paths: List(OnlyPath),
) -> Option(fn(TestInfo) -> Bool) {
  case paths {
    [] -> filter
    _ -> Some(fn(info) { is_selected(filter, paths, info) })
  }
}

fn is_selected(
  filter: Option(fn(TestInfo) -> Bool),
  paths: List(OnlyPath),
  info: TestInfo,
) -> Bool {
  selection.is_selected(paths, get_test_info_names(info))
  && unwrap(filter, has_no_filter)(info)
}

fn run_output(builder: RunBuilder) -> Output {
  case builder.output {
    Some(output) -> output
    None -> default_output()
  }
}

fn run_selected(builder: RunBuilder, paths: List(OnlyPath)) -> RunReport {
  let keep = get_selection_filter(builder.test_filter, paths)
  let selected_runs = apply_test_filter(builder.suite_runs, keep)
  let total = count_total_tests(selected_runs)
  let suite_runs_with_infos = get_suite_runs_with_infos(selected_runs, [])
  let suite_infos = list.map(suite_runs_with_infos, get_suite_info_of_pair)

  let output = run_output(builder)

  let coverage_state = start_coverage(builder.coverage)

  let completed0 = 0
  let progress_reporter0 = builder.progress_reporter
  let completed1 = start_progress(progress_reporter0, completed0, total, output)

  let all_suites_timeout_ms = builder.config.default_timeout_ms
  let before_all_result =
    run_suite_level_hooks(
      SuiteSetup(
        hooks: get_all_suites_hooks(
          selected_runs,
          builder.runner_before_all_suites,
        ),
        input: suite_infos,
        scope: [],
        timeout_ms: all_suites_timeout_ms,
      ),
      None,
    )

  let #(collected, completed2, all_suites_setup_process_after_run) = case
    before_all_result
  {
    SuiteSetupRan(setup_process: all_suites_setup_process) ->
      run_suites_with_hooks(
        suite_runs_with_infos,
        builder.config,
        progress_reporter0,
        output,
        total,
        completed1,
        builder.runner_before_each_suite,
        builder.runner_after_each_suite,
        builder.runner_before_each_test,
        builder.runner_after_each_test,
        keep,
        Collected(tests: [], hook_failures: []),
        all_suites_setup_process,
      )
    SuiteSetupFailed(setup_process: all_suites_setup_process, message: message) -> {
      let setup_failures =
        get_setup_failed_results_from_suites(
          suite_infos,
          "before_all_suites",
          message,
        )
      let completed_after_failures =
        handle_test_finished_progress_results(
          progress_reporter0,
          output,
          completed1,
          total,
          setup_failures,
        )
      #(
        Collected(tests: setup_failures, hook_failures: []),
        completed_after_failures,
        get_live_suite_setup_process(all_suites_setup_process),
      )
    }
  }

  let after_all_failures =
    handle_suite_scope(
      SuiteTeardown(
        hooks: get_all_suites_hooks(
          selected_runs,
          builder.runner_after_all_suites,
        ),
        input: suite_infos,
        scope: [],
        timeout_ms: all_suites_timeout_ms,
        hook_kind: AfterAllSuitesHook,
        setup: BeforeAllSuitesHook,
      ),
      all_suites_setup_process_after_run,
    )

  let hook_failures = append(collected.hook_failures, after_all_failures)
  let report =
    run_report(
      tests: collected.tests,
      hook_failures: hook_failures,
      reporter_crashes: [],
    )
    |> set_no_tests_allowed(builder.no_tests_allowed)

  let counts = summary.count(report)
  save_final_progress(progress_reporter0, completed2, total, counts, output)

  let report =
    run_report(
      tests: collected.tests,
      hook_failures: hook_failures,
      reporter_crashes: save_results_reporters(
        builder.results_reporters,
        report,
        output,
      ),
    )
    |> set_no_tests_allowed(builder.no_tests_allowed)

  let coverage_succeeded =
    handle_coverage(
      coverage_state,
      output,
      run_outcome(report, builder.should_exit_on_failure),
    )

  build_maybe_exit_on_failure(
    builder.should_exit_on_failure,
    report,
    coverage_succeeded,
  )

  report
}

/// `report`, with a run of no test allowed when `allowed` is `True`.
fn set_no_tests_allowed(report: RunReport, allowed: Bool) -> RunReport {
  case allowed {
    True -> types.set_allow_no_tests(report)
    False -> report
  }
}

/// Each suite run with the `SuiteInfo` of its suite, so the hooks of a
/// suite always get the info of the suite that runs.
fn get_suite_runs_with_infos(
  suite_runs: List(SuiteRun),
  reversed: List(#(SuiteRun, SuiteInfo)),
) -> List(#(SuiteRun, SuiteInfo)) {
  case suite_runs {
    [] -> reverse(reversed)
    [suite_run, ..rest] ->
      get_suite_runs_with_infos(rest, [
        #(suite_run, get_suite_info_from_suite_run(suite_run)),
        ..reversed
      ])
  }
}

fn get_suite_info_of_pair(pair: #(SuiteRun, SuiteInfo)) -> SuiteInfo {
  pair.1
}

fn get_suite_info_from_suite_run(suite_run: SuiteRun) -> SuiteInfo {
  let source = get_suite_source_from_tests(suite_run.tests)
  SuiteInfo(
    name: suite.name(suite_run.suite),
    tests: suite_run.tests,
    source: source,
  )
}

fn get_suite_source_from_tests(tests: List(types.TestInfo)) -> Option(String) {
  case tests {
    [] -> None
    [
      types.TestInfo(
        source: source,
        name: _name,
        groups: _groups,
        tags: _tags,
        kind: _kind,
      ),
      ..rest
    ] -> get_suite_source_from_tests_with_first(source, rest)
  }
}

fn get_suite_source_from_tests_with_first(
  first: Option(String),
  rest: List(types.TestInfo),
) -> Option(String) {
  case first {
    None -> None
    Some(value) -> get_common_source(value, rest)
  }
}

fn has_matching_sources(value: String, rest: List(types.TestInfo)) -> Bool {
  case rest {
    [] -> True
    [types.TestInfo(source: Some(source), ..), ..next] if source == value ->
      has_matching_sources(value, next)
    _ -> False
  }
}

fn run_suite_hook(call: SuiteHookCall(input)) -> Result(Nil, String) {
  call.hook(call.input)
}

fn get_live_suite_setup_process(
  setup_process: Option(SuiteSetupProcess(input)),
) -> Option(SuiteScopeSetupProcess(input)) {
  case setup_process {
    Some(setup_process) ->
      Some(SuiteSetupProcessAlive(setup_process: setup_process))
    None -> None
  }
}

/// Look again at a setup process that was alive. The check takes the down
/// message of a stopped setup process, so its reason is kept in `SuiteSetupProcessGone`.
fn restore_suite_setup_process(
  setup_process: Option(SuiteScopeSetupProcess(input)),
) -> Option(SuiteScopeSetupProcess(input)) {
  case setup_process {
    Some(SuiteSetupProcessAlive(setup_process: alive)) ->
      Some(checked_suite_setup_process(
        validate_setup_process(alive) |> result.map_error(format_sandbox_error),
      ))
    _ -> setup_process
  }
}

fn checked_suite_setup_process(
  checked: Result(SuiteSetupProcess(input), String),
) -> SuiteScopeSetupProcess(input) {
  case checked {
    Ok(alive) -> SuiteSetupProcessAlive(setup_process: alive)
    Error(reason) -> SuiteSetupProcessGone(reason: reason, not_run: [])
  }
}

/// Run suite-level setup hooks in order, in the setup process of their
/// scope, and stop at the first failure or when the setup process exits. The
/// first hook starts the setup process, so a resource that a hook starts lives
/// until the setup process stops after the teardown hooks. Each hook gets the
/// timeout of the scope.
///
/// A hook that returns `Error`, crashes or times out is a failure of the
/// hook. A setup process that exits, while a hook runs or between two
/// hooks, stops the setup.
fn run_suite_level_hooks(
  setup: SuiteSetup(input),
  setup_process: Option(SuiteSetupProcess(input)),
) -> SuiteSetupResult(input) {
  case setup.hooks {
    [] ->
      SuiteSetupRan(setup_process: get_live_suite_setup_process(setup_process))
    [hook, ..rest] ->
      suite_setup_result(
        SuiteSetup(..setup, hooks: rest),
        run_in_setup_process(
          setup_process,
          setup.timeout_ms,
          run_suite_hook,
          SuiteHookCall(hook: hook, input: setup.input),
        ),
      )
  }
}

fn suite_setup_result(
  rest: SuiteSetup(input),
  setup_process_result: SetupProcessResult(
    SuiteHookCall(input),
    Result(Nil, String),
  ),
) -> SuiteSetupResult(input) {
  case setup_process_result {
    SetupProcessReturned(setup_process: setup_process, value: Ok(Nil)) ->
      run_suite_level_hooks(rest, Some(setup_process))
    SetupProcessReturned(setup_process: setup_process, value: Error(message)) ->
      SuiteSetupFailed(setup_process: Some(setup_process), message: message)
    SetupProcessCaught(setup_process: setup_process, reason: reason) ->
      SuiteSetupFailed(
        setup_process: Some(setup_process),
        message: format_suite_hook_crash_message(rest.scope, reason),
      )
    SetupProcessTimedOut ->
      SuiteSetupFailed(
        setup_process: None,
        message: format_suite_hook_timeout_message(rest.scope),
      )
    SetupProcessExited(reason: reason) | SetupProcessLost(reason: reason) ->
      SuiteSetupRan(
        setup_process: Some(SuiteSetupProcessGone(reason: reason, not_run: [])),
      )
  }
}

/// End a suite-level scope: report a setup process that stopped while the suites
/// ran, run every teardown hook (in the setup process while it is alive, else in
/// a new setup process), then stop the setup process. Gives the failures in the order that
/// they happened.
fn handle_suite_scope(
  teardown: SuiteTeardown(input),
  setup_process: Option(SuiteScopeSetupProcess(input)),
) -> List(HookFailure) {
  case setup_process, teardown.hooks {
    None, _ -> run_suite_teardown(teardown, None, [])
    Some(SuiteSetupProcessGone(reason: reason, not_run: not_run)), _ ->
      run_suite_teardown(teardown, None, [
        build_suite_setup_stopped(teardown, reason, not_run),
      ])
    Some(SuiteSetupProcessAlive(setup_process: alive)), [] ->
      stop_checked_suite_setup_process(
        teardown,
        validate_setup_process(alive) |> result.map_error(format_sandbox_error),
      )
    Some(SuiteSetupProcessAlive(setup_process: alive)), _ ->
      run_suite_teardown(teardown, Some(alive), [])
  }
}

/// Run the teardown hooks, then stop the last setup process.
fn run_suite_teardown(
  teardown: SuiteTeardown(input),
  setup_process: Option(SuiteSetupProcess(input)),
  failures_rev: List(HookFailure),
) -> List(HookFailure) {
  let #(last_setup_process, next_failures_rev) =
    run_suite_teardown_hooks(
      teardown,
      teardown.hooks,
      setup_process,
      failures_rev,
    )
  let _stopped = option.map(last_setup_process, stop_setup_process)
  reverse(next_failures_rev)
}

/// Stop the setup process of a scope with no teardown hook, or report that it
/// stopped already.
fn stop_checked_suite_setup_process(
  teardown: SuiteTeardown(input),
  checked: Result(SuiteSetupProcess(input), String),
) -> List(HookFailure) {
  case checked {
    Ok(setup_process) -> {
      stop_setup_process(setup_process)
      []
    }
    Error(reason) -> [build_suite_setup_stopped(teardown, reason, [])]
  }
}

fn build_suite_setup_stopped(
  teardown: SuiteTeardown(input),
  reason: String,
  not_run: List(List(String)),
) -> HookFailure {
  SetupStopped(
    setup: teardown.setup,
    path: teardown.scope,
    reason: reason,
    not_run: not_run,
  )
}

/// Run every suite-level teardown hook, also after one fails, and give
/// the failures newest first, in front of `failures_rev`. After a timeout
/// or an exit of the setup process, the next hook runs in a new setup process. A setup process
/// that stopped before a hook started means that the setup stopped: the
/// hook runs again in a new setup process, so it never stays not run.
fn run_suite_teardown_hooks(
  teardown: SuiteTeardown(input),
  hooks: List(fn(input) -> Result(Nil, String)),
  setup_process: Option(SuiteSetupProcess(input)),
  failures_rev: List(HookFailure),
) -> #(Option(SuiteSetupProcess(input)), List(HookFailure)) {
  case hooks {
    [] -> #(setup_process, failures_rev)
    [hook, ..rest] ->
      build_suite_teardown_result(
        teardown,
        hook,
        rest,
        run_in_setup_process(
          setup_process,
          teardown.timeout_ms,
          run_suite_hook,
          SuiteHookCall(hook: hook, input: teardown.input),
        ),
        failures_rev,
      )
  }
}

fn build_suite_teardown_result(
  teardown: SuiteTeardown(input),
  hook: fn(input) -> Result(Nil, String),
  rest: List(fn(input) -> Result(Nil, String)),
  setup_process_result: SetupProcessResult(
    SuiteHookCall(input),
    Result(Nil, String),
  ),
  failures_rev: List(HookFailure),
) -> #(Option(SuiteSetupProcess(input)), List(HookFailure)) {
  case setup_process_result {
    SetupProcessReturned(setup_process: setup_process, value: Ok(Nil)) ->
      run_suite_teardown_hooks(
        teardown,
        rest,
        Some(setup_process),
        failures_rev,
      )
    SetupProcessReturned(setup_process: setup_process, value: Error(message)) ->
      run_suite_teardown_hooks(
        teardown,
        rest,
        Some(setup_process),
        add_hook_failure(teardown, message, failures_rev),
      )
    SetupProcessCaught(setup_process: setup_process, reason: reason) ->
      run_suite_teardown_hooks(
        teardown,
        rest,
        Some(setup_process),
        add_hook_failure(
          teardown,
          format_suite_hook_crash_message(teardown.scope, reason),
          failures_rev,
        ),
      )
    SetupProcessTimedOut ->
      run_suite_teardown_hooks(
        teardown,
        rest,
        None,
        add_hook_failure(
          teardown,
          format_suite_hook_timeout_message(teardown.scope),
          failures_rev,
        ),
      )
    SetupProcessExited(reason: reason) ->
      run_suite_teardown_hooks(
        teardown,
        rest,
        None,
        add_hook_failure(
          teardown,
          format_suite_hook_crash_message(teardown.scope, reason),
          failures_rev,
        ),
      )
    SetupProcessLost(reason: reason) ->
      run_suite_teardown_hooks(teardown, [hook, ..rest], None, [
        build_suite_setup_stopped(teardown, reason, []),
        ..failures_rev
      ])
  }
}

/// Put a failure of a teardown hook in front of `failures_rev`.
fn add_hook_failure(
  teardown: SuiteTeardown(input),
  message: String,
  failures_rev: List(HookFailure),
) -> List(HookFailure) {
  [
    TeardownFailed(
      hook: teardown.hook_kind,
      path: teardown.scope,
      message: message,
    ),
    ..failures_rev
  ]
}

/// `hook crashed: <reason>` for a hook of the whole run, and
/// `hook crashed in <suite>: <reason>` for a hook of one suite.
fn format_suite_hook_crash_message(
  scope: List(String),
  reason: String,
) -> String {
  format_suite_scope_message("hook crashed", scope) <> ": " <> reason
}

/// `hook timed out` for a hook of the whole run, and
/// `hook timed out in <suite>` for a hook of one suite.
fn format_suite_hook_timeout_message(scope: List(String)) -> String {
  format_suite_scope_message("hook timed out", scope)
}

/// The text, then ` in <suite>` for a scope of one suite.
fn format_suite_scope_message(text: String, scope: List(String)) -> String {
  case scope {
    [] -> text
    _ -> text <> " in " <> join(scope, " > ")
  }
}

fn run_suites_with_hooks(
  suite_runs: List(#(SuiteRun, SuiteInfo)),
  default_config: ParallelConfig,
  progress_reporter: Option(ProgressReporter),
  output: Output,
  total: Int,
  completed: Int,
  before_each_suite_hooks: List(fn(SuiteInfo) -> Result(Nil, String)),
  after_each_suite_hooks: List(fn(SuiteInfo) -> Result(Nil, String)),
  runner_before_each_test: List(fn(types.TestInfo) -> Result(Nil, String)),
  runner_after_each_test: List(fn(types.TestInfo) -> Result(Nil, String)),
  keep: Option(fn(TestInfo) -> Bool),
  collected: Collected,
  all_suites_setup_process: Option(SuiteScopeSetupProcess(List(SuiteInfo))),
) -> #(Collected, Int, Option(SuiteScopeSetupProcess(List(SuiteInfo)))) {
  let checked_setup_process =
    restore_suite_setup_process(all_suites_setup_process)
  case suite_runs {
    [] -> #(collected, completed, checked_setup_process)
    [
      #(SuiteRun(suite: suite, config_override: override, ..), suite_info),
      ..rest
    ] -> {
      let suite_run =
        SuiteTests(
          suite: suite,
          config: suite_run_config(default_config, override),
          info: suite_info,
          progress_reporter: progress_reporter,
          output: output,
          total: total,
          completed: completed,
          runner_before_each_test: runner_before_each_test,
          runner_after_each_test: runner_after_each_test,
          keep: keep,
        )
      let #(suite_collected, completed_after_suite, setup_process_after_suite) =
        run_suite_in_run(
          suite_run,
          before_each_suite_hooks,
          after_each_suite_hooks,
          checked_setup_process,
        )
      run_suites_with_hooks(
        rest,
        default_config,
        progress_reporter,
        output,
        total,
        completed_after_suite,
        before_each_suite_hooks,
        after_each_suite_hooks,
        runner_before_each_test,
        runner_after_each_test,
        keep,
        Collected(
          tests: append(collected.tests, suite_collected.tests),
          hook_failures: append(
            collected.hook_failures,
            suite_collected.hook_failures,
          ),
        ),
        setup_process_after_suite,
      )
    }
  }
}

/// Run one suite in the scope of the whole run. After the setup process of the
/// run stopped, no suite-level hook runs.
fn run_suite_in_run(
  suite_run: SuiteTests,
  before_each_suite_hooks: List(fn(SuiteInfo) -> Result(Nil, String)),
  after_each_suite_hooks: List(fn(SuiteInfo) -> Result(Nil, String)),
  all_suites_setup_process: Option(SuiteScopeSetupProcess(List(SuiteInfo))),
) -> #(Collected, Int, Option(SuiteScopeSetupProcess(List(SuiteInfo)))) {
  case all_suites_setup_process {
    Some(SuiteSetupProcessGone(..)) ->
      run_suite_after_run_setup_stopped(suite_run, all_suites_setup_process)
    _ ->
      run_one_suite(
        suite_run,
        before_each_suite_hooks,
        after_each_suite_hooks,
        all_suites_setup_process,
      )
  }
}

/// Run a suite after the setup process of the whole run stopped. No suite-level
/// hook runs, and the executor gives `SetupFailed` to each test.
fn run_suite_after_run_setup_stopped(
  suite_run: SuiteTests,
  all_suites_setup_process: Option(SuiteScopeSetupProcess(List(SuiteInfo))),
) -> #(Collected, Int, Option(SuiteScopeSetupProcess(List(SuiteInfo)))) {
  let result =
    run_suite_tests(
      suite_run,
      get_outer_setup(BeforeAllSuitesHook, [], all_suites_setup_process),
    )
  #(
    Collected(tests: result.results, hook_failures: result.hook_failures),
    result.completed,
    get_stopped_suite_setup_process(
      all_suites_setup_process,
      BeforeAllSuitesHook,
      result.outer_setups,
    ),
  )
}

/// Run `before_each_suite`, then the tests of one suite, then
/// `after_each_suite`. A failed `before_each_suite` hook gives
/// `SetupFailed` to every test of the suite. The executor checks the setup process
/// of the whole run and the setup process of the suite before each test starts.
fn run_one_suite(
  suite_run: SuiteTests,
  before_each_suite_hooks: List(fn(SuiteInfo) -> Result(Nil, String)),
  after_each_suite_hooks: List(fn(SuiteInfo) -> Result(Nil, String)),
  all_suites_setup_process: Option(SuiteScopeSetupProcess(List(SuiteInfo))),
) -> #(Collected, Int, Option(SuiteScopeSetupProcess(List(SuiteInfo)))) {
  let suite_scope = [suite_run.info.name]
  let before_result =
    run_suite_level_hooks(
      SuiteSetup(
        hooks: before_each_suite_hooks,
        input: suite_run.info,
        scope: suite_scope,
        timeout_ms: suite_run.config.default_timeout_ms,
      ),
      None,
    )
  let #(
    tests_collected,
    completed_after_tests,
    all_setup_process,
    suite_setup_process,
  ) = case before_result {
    SuiteSetupFailed(setup_process: setup_process, message: message) -> {
      let setup_failures =
        get_setup_failed_results_from_tests(
          suite_run.info.tests,
          "before_each_suite",
          message,
        )
      #(
        Collected(tests: setup_failures, hook_failures: []),
        handle_test_finished_progress_results(
          suite_run.progress_reporter,
          suite_run.output,
          suite_run.completed,
          suite_run.total,
          setup_failures,
        ),
        all_suites_setup_process,
        get_live_suite_setup_process(setup_process),
      )
    }
    SuiteSetupRan(setup_process: suite_setup_process) -> {
      let result =
        run_suite_tests(
          suite_run,
          append(
            get_outer_setup(BeforeAllSuitesHook, [], all_suites_setup_process),
            get_outer_setup(
              BeforeEachSuiteHook,
              suite_scope,
              suite_setup_process,
            ),
          ),
        )
      #(
        Collected(tests: result.results, hook_failures: result.hook_failures),
        result.completed,
        get_stopped_suite_setup_process(
          all_suites_setup_process,
          BeforeAllSuitesHook,
          result.outer_setups,
        ),
        get_stopped_suite_setup_process(
          suite_setup_process,
          BeforeEachSuiteHook,
          result.outer_setups,
        ),
      )
    }
  }
  let after_each_failures =
    handle_suite_scope(
      SuiteTeardown(
        hooks: after_each_suite_hooks,
        input: suite_run.info,
        scope: suite_scope,
        timeout_ms: suite_run.config.default_timeout_ms,
        hook_kind: AfterEachSuiteHook,
        setup: BeforeEachSuiteHook,
      ),
      suite_setup_process,
    )
  #(
    Collected(
      tests: tests_collected.tests,
      hook_failures: append(tests_collected.hook_failures, after_each_failures),
    ),
    completed_after_tests,
    all_setup_process,
  )
}

/// Run the tests of one suite in the executor, inside `outer_setups`.
fn run_suite_tests(
  suite_run: SuiteTests,
  outer_setups: List(OuterSetup),
) -> RunTreeParallelWithReporterResult {
  suite.run(
    suite_run.suite,
    suite.RunInput(
      config: suite_run.config,
      keep: suite_run.keep,
      progress_reporter: suite_run.progress_reporter,
      write: get_output_out(suite_run.output),
      total: suite_run.total,
      completed: suite_run.completed,
      before_each_test: suite_run.runner_before_each_test,
      after_each_test: suite_run.runner_after_each_test,
      outer_setups: outer_setups,
    ),
  )
}

/// The suite-level setup of `setup_process` as the executor sees it: no setup
/// when it has no setup process.
fn get_outer_setup(
  setup: SetupHook,
  scope: List(String),
  setup_process: Option(SuiteScopeSetupProcess(input)),
) -> List(OuterSetup) {
  case setup_process {
    None -> []
    Some(SuiteSetupProcessAlive(setup_process: alive)) -> [
      SetupRunning(setup: setup, path: scope, check_setup_process: fn() {
        validate_suite_setup_process(alive)
      }),
    ]
    Some(SuiteSetupProcessGone(reason: reason, not_run: not_run)) -> [
      parallel.SetupStopped(
        setup: setup,
        path: scope,
        reason: reason,
        not_run: not_run,
      ),
    ]
  }
}

fn validate_suite_setup_process(
  setup_process: SuiteSetupProcess(input),
) -> Result(Nil, String) {
  validate_setup_process(setup_process)
  |> result.map_error(format_sandbox_error)
  |> result.replace(Nil)
}

/// The setup process after the executor ran: gone when the executor saw the
/// setup `setup` stopped. The check of the executor took the down message of
/// the setup process, so its reason comes from `outer_setups`, with the tests that
/// the executor did not run because of it.
fn get_stopped_suite_setup_process(
  setup_process: Option(SuiteScopeSetupProcess(input)),
  setup: SetupHook,
  outer_setups: List(OuterSetup),
) -> Option(SuiteScopeSetupProcess(input)) {
  case setup_process, find_stopped_setup_process(outer_setups, setup) {
    Some(_), Ok(gone) -> Some(gone)
    _, _ -> setup_process
  }
}

/// The first of `outer_setups` that says the setup `setup` stopped, as
/// a gone setup process.
fn find_stopped_setup_process(
  outer_setups: List(OuterSetup),
  setup: SetupHook,
) -> Result(SuiteScopeSetupProcess(input), Nil) {
  case outer_setups {
    [] -> Error(Nil)
    [get_outer_setup, ..rest] ->
      get_stopped_setup_process_or_next(
        get_stopped_setup_process(get_outer_setup, setup),
        rest,
        setup,
      )
  }
}

fn get_stopped_setup_process_or_next(
  found: Result(SuiteScopeSetupProcess(input), Nil),
  rest: List(OuterSetup),
  setup: SetupHook,
) -> Result(SuiteScopeSetupProcess(input), Nil) {
  case found {
    Ok(gone) -> Ok(gone)
    Error(Nil) -> find_stopped_setup_process(rest, setup)
  }
}

fn get_stopped_setup_process(
  outer_setup: OuterSetup,
  setup: SetupHook,
) -> Result(SuiteScopeSetupProcess(input), Nil) {
  case outer_setup {
    parallel.SetupStopped(
      setup: stopped,
      path: _,
      reason: reason,
      not_run: not_run,
    )
      if stopped == setup
    -> Ok(SuiteSetupProcessGone(reason: reason, not_run: not_run))
    _ -> Error(Nil)
  }
}

fn get_setup_failed_results_from_suites(
  suites: List(SuiteInfo),
  operator: String,
  message: String,
) -> List(TestResult) {
  get_setup_failed_results_from_suites_rev(suites, operator, message, [])
  |> reverse()
}

fn get_setup_failed_results_from_suites_rev(
  suites: List(SuiteInfo),
  operator: String,
  message: String,
  reversed: List(TestResult),
) -> List(TestResult) {
  case suites {
    [] -> reversed
    [suite, ..rest] ->
      get_setup_failed_results_from_suites_rev(
        rest,
        operator,
        message,
        get_setup_failed_results_from_tests_rev(
          suite.tests,
          operator,
          message,
          reversed,
        ),
      )
  }
}

fn get_setup_failed_results_from_tests(
  tests: List(types.TestInfo),
  operator: String,
  message: String,
) -> List(TestResult) {
  get_setup_failed_results_from_tests_rev(tests, operator, message, [])
  |> reverse()
}

fn get_setup_failed_results_from_tests_rev(
  tests: List(types.TestInfo),
  operator: String,
  message: String,
  reversed: List(TestResult),
) -> List(TestResult) {
  case tests {
    [] -> reversed
    [test_info, ..rest] ->
      get_setup_failed_results_from_tests_rev(rest, operator, message, [
        get_setup_failed_result_for_test_info(test_info, operator, message),
        ..reversed
      ])
  }
}

fn get_setup_failed_result_for_test_info(
  info: types.TestInfo,
  operator: String,
  message: String,
) -> TestResult {
  let types.TestInfo(
    name: name,
    groups: groups,
    tags: tags,
    kind: kind,
    source: _source,
  ) = info
  types.TestResult(
    name: name,
    groups: groups,
    status: SetupFailed,
    duration_ms: 0,
    tags: tags,
    failures: [build_hook_failure(operator, message)],
    kind: kind,
  )
}

fn build_hook_failure(operator: String, message: String) -> AssertionFailure {
  types.AssertionFailure(operator: operator, message: message, payload: None)
}

fn handle_test_finished_progress(
  progress_reporter: Option(ProgressReporter),
  output: Output,
  completed: Int,
  total: Int,
  result: TestResult,
) -> Int {
  let next_completed = completed + 1
  case progress_reporter {
    None -> next_completed
    Some(reporter) -> {
      save_progress_event(
        reporter,
        TestFinishedProgress(
          completed: next_completed,
          total: total,
          result: result,
        ),
        output,
      )
      next_completed
    }
  }
}

fn handle_test_finished_progress_results(
  progress_reporter: Option(ProgressReporter),
  output: Output,
  completed: Int,
  total: Int,
  results: List(TestResult),
) -> Int {
  case results {
    [] -> completed
    [result, ..rest] ->
      handle_test_finished_progress_results(
        progress_reporter,
        output,
        handle_test_finished_progress(
          progress_reporter,
          output,
          completed,
          total,
          result,
        ),
        total,
        rest,
      )
  }
}

fn default_output() -> Output {
  Output(out: print, error: print_error)
}

/// The output of a silent run: normal output is dropped, and errors still
/// go to the standard error stream.
fn silent_output() -> Output {
  Output(out: omit_output, error: print_error)
}

fn omit_output(_text: String) -> Nil {
  Nil
}

fn build_maybe_exit_on_failure(
  should_exit: Bool,
  report: RunReport,
  coverage_succeeded: Bool,
) -> Nil {
  case is_stop_required(should_exit, report, coverage_succeeded) {
    // Gleam 1.13 and older halt the BEAM with status 0 at once when `main`
    // returns. `end_program` does not return, so `main` does not return, no
    // line after `runner.run` runs, and the status stays 1.
    True -> stop_program(1)
    False -> Nil
  }
}

/// The suite runs that keep at least one test, each with only the tests
/// that the filter keeps. A suite with no test to run is left out, with or
/// without a filter, so its suite hooks do not run.
fn apply_test_filter(
  suite_runs: List(SuiteRun),
  predicate: Option(fn(TestInfo) -> Bool),
) -> List(SuiteRun) {
  apply_suite_filter(suite_runs, unwrap(predicate, has_no_filter), [])
}

fn has_no_filter(_info: TestInfo) -> Bool {
  True
}

fn apply_suite_filter(
  suite_runs: List(SuiteRun),
  keep: fn(TestInfo) -> Bool,
  kept_rev: List(SuiteRun),
) -> List(SuiteRun) {
  case suite_runs {
    [] -> reverse(kept_rev)
    [suite_run, ..rest] ->
      apply_suite_filter(
        rest,
        keep,
        add_kept_suite_run(
          suite_run,
          list.filter(suite_run.tests, keep),
          kept_rev,
        ),
      )
  }
}

/// Add the suite run with the tests `kept`, when there is at least one.
fn add_kept_suite_run(
  suite_run: SuiteRun,
  kept: List(TestInfo),
  kept_rev: List(SuiteRun),
) -> List(SuiteRun) {
  case kept {
    [] -> kept_rev
    _ -> [SuiteRun(..suite_run, tests: kept), ..kept_rev]
  }
}

/// The hooks around all suites: none when no suite has a test to run.
fn get_all_suites_hooks(
  suite_runs: List(SuiteRun),
  hooks: List(hook),
) -> List(hook) {
  case suite_runs {
    [] -> []
    _ -> hooks
  }
}

fn suite_run_config(
  default_config: ParallelConfig,
  override: Option(ParallelConfig),
) -> ParallelConfig {
  case override {
    None -> default_config
    Some(config) -> config
  }
}

@external(erlang, "dream_test_coverage_ffi", "environment_variable")
fn get_environment_variable(name: String) -> Result(String, Nil)

fn start_coverage(request: CoverageRequest) -> CoverageState {
  case request {
    NoCoverage -> CoverageOff
    AlwaysCoverage(config) -> start_coverage_with(config)
    CoverageFromEnvironment(config) ->
      start_coverage_from_environment(
        get_environment_variable(coverage_environment_variable),
        config,
      )
  }
}

fn start_coverage_with(config: CoverageConfig) -> CoverageState {
  get_coverage_state_from_start(coverage.start(config), config)
}

fn start_coverage_from_environment(
  value: Result(String, Nil),
  config: CoverageConfig,
) -> CoverageState {
  case value {
    Error(Nil) -> CoverageOff
    Ok("1") | Ok("true") -> start_coverage_with(config)
    Ok("0") | Ok("false") -> CoverageOff
    Ok(other) ->
      CoverageStartFailed(coverage.InvalidEnvironmentValue(
        name: coverage_environment_variable,
        value: other,
      ))
  }
}

fn get_coverage_state_from_start(
  result: Result(CoverageSession, coverage.CoverageError),
  config: CoverageConfig,
) -> CoverageState {
  case result {
    Ok(session) -> CoverageRunning(session, config)
    Error(error) -> CoverageStartFailed(error)
  }
}

/// Print the coverage table to the reporter output, or the coverage failure
/// block to the error output (once, after the results reporters).
/// Returns `False` on error.
fn handle_coverage(
  state: CoverageState,
  output: Output,
  outcome: RunOutcome,
) -> Bool {
  case state {
    CoverageOff -> True
    CoverageRunning(session, config) ->
      save_coverage_result(coverage.finish(session), config, output, outcome)
    CoverageStartFailed(error) -> save_coverage_error(error, output, outcome)
  }
}

fn save_coverage_result(
  result: Result(CoverageReport, coverage.CoverageError),
  config: CoverageConfig,
  output: Output,
  outcome: RunOutcome,
) -> Bool {
  case result {
    Ok(report) -> save_measured_coverage(report, config, output, outcome)
    Error(error) -> save_coverage_error(error, output, outcome)
  }
}

fn save_minimum_result(
  result: Result(Nil, coverage.CoverageError),
  output: Output,
  outcome: RunOutcome,
) -> Bool {
  case result {
    Ok(Nil) -> True
    Error(error) -> save_coverage_error(error, output, outcome)
  }
}

fn save_coverage_error(
  error: coverage.CoverageError,
  output: Output,
  outcome: RunOutcome,
) -> Bool {
  let Output(out: _out, error: write_error) = output
  write_error(format_failure(error: error, outcome: outcome))
  False
}

fn run_outcome(report: RunReport, exit_on_failure: Bool) -> RunOutcome {
  let tests = get_tests(report)
  let counts = summary.count(report)
  RunOutcome(
    passed: list.count(tests, is_passed),
    failed: list.count(tests, is_failure),
    teardown_failed: counts.teardown_failed,
    setup_stopped: counts.setup_stopped,
    reporters_crashed: list.length(get_reporter_crashes(report)),
    no_tests_ran: has_failed_without_tests(report),
    exit_on_failure: exit_on_failure,
  )
}

fn is_passed(result: TestResult) -> Bool {
  result.status == Passed
}

fn is_failure(result: TestResult) -> Bool {
  types.is_failure(result.status)
}

fn save_progress_event(
  reporter: ProgressReporter,
  event: ProgressEvent,
  output: Output,
) -> Nil {
  get_output_out(output)(line(reporter, event))
}

/// Write the report of each results reporter in list order, and return
/// the reporters that crashed. A crash does not stop the run: the runner
/// writes a named error to the error output and goes on with the next
/// reporter. Positions start at 1 and count every reporter in the list.
fn save_results_reporters(
  reporters: List(ResultsReporter),
  report: RunReport,
  output: Output,
) -> List(ReporterCrash) {
  save_results_reporters_loop(reporters, report, output, 1, [])
}

fn save_results_reporters_loop(
  reporters: List(ResultsReporter),
  report: RunReport,
  output: Output,
  position: Int,
  crashes_in_reverse: List(ReporterCrash),
) -> List(ReporterCrash) {
  case reporters {
    [] -> reverse(crashes_in_reverse)
    [reporter, ..rest] ->
      save_results_reporters_loop(
        rest,
        report,
        output,
        position + 1,
        append(
          save_results_reporter(reporter, report, output, position),
          crashes_in_reverse,
        ),
      )
  }
}

/// Write the report of one results reporter, and return its crash when
/// its render function crashed, else `[]`.
fn save_results_reporter(
  reporter: ResultsReporter,
  report: RunReport,
  output: Output,
  position: Int,
) -> List(ReporterCrash) {
  case reporter {
    Bdd(config) -> save_report_text(output, bdd.render(config, report))
    Json(config) -> save_report_text(output, json.render(config, report))
    Custom(render) ->
      save_custom_report(
        run_catching(render, report) |> result.map_error(format_sandbox_error),
        output.out,
        output.error,
        position,
      )
  }
}

fn save_custom_report(
  rendered: Result(String, String),
  write_out: fn(String) -> Nil,
  write_error: fn(String) -> Nil,
  position: Int,
) -> List(ReporterCrash) {
  case rendered {
    Ok(text) -> {
      write_out(text)
      []
    }
    Error(crash) -> {
      write_error(build_custom_reporter_crash(position, crash))
      [ReporterCrash(position: position, reason: crash)]
    }
  }
}

fn build_custom_reporter_crash(position: Int, crash: String) -> String {
  "\nResults reporter failed\n"
  <> "  The Custom results reporter at position "
  <> to_string(position)
  <> " in runner.results_reporters crashed: "
  <> get_shown_crash_reason(format_one_line(crash))
  <> "\n"
  <> "  Reason: its render function crashed, so this reporter wrote no report.\n"
  <> "  Fix: make the render function return a String for every RunReport.\n"
  <> "\n"
}

/// The lines of `text`, each without the spaces at its start, joined with
/// one space.
fn format_one_line(text: String) -> String {
  text
  |> split("\n")
  |> list.map(trim_start)
  |> join(" ")
}

/// `reason`, or its first `shown_crash_reason_length` characters and a
/// note that says where the full reason is.
fn get_shown_crash_reason(reason: String) -> String {
  case string.length(reason) > shown_crash_reason_length {
    True ->
      slice(reason, 0, shown_crash_reason_length)
      <> " ... (cut at "
      <> to_string(shown_crash_reason_length)
      <> " characters, and types.report_reporter_crashes has the full reason)"
    False -> reason
  }
}

fn get_output_out(output: Output) -> fn(String) -> Nil {
  let Output(out: out, error: _error) = output
  out
}

fn count_total_tests(suite_runs: List(SuiteRun)) -> Int {
  fold(suite_runs, 0, add_test_count)
}

fn add_test_count(count: Int, suite_run: SuiteRun) -> Int {
  count + list.length(suite_run.tests)
}

// ============================================================================
// Suite run list helpers (no anonymous fns)
// ============================================================================

fn suites_to_suite_runs_default(
  suites: List(TestSuite),
  reversed: List(SuiteRun),
) -> List(SuiteRun) {
  case suites {
    [] -> reverse(reversed)
    [suite, ..rest] ->
      suites_to_suite_runs_default(rest, [
        SuiteRun(suite: suite, config_override: None, tests: suite.tests(suite)),
        ..reversed
      ])
  }
}

fn suites_to_suite_runs_with_override(
  config: ParallelConfig,
  suites: List(TestSuite),
  reversed: List(SuiteRun),
) -> List(SuiteRun) {
  case suites {
    [] -> reverse(reversed)
    [suite, ..rest] ->
      suites_to_suite_runs_with_override(config, rest, [
        SuiteRun(
          suite: suite,
          config_override: Some(config),
          tests: suite.tests(suite),
        ),
        ..reversed
      ])
  }
}

fn add_default_suite_runs(
  existing: List(SuiteRun),
  suites: List(TestSuite),
) -> List(SuiteRun) {
  append(existing, suites_to_suite_runs_default(suites, []))
}

fn add_custom_suite_runs(
  existing: List(SuiteRun),
  config: ParallelConfig,
  suites: List(TestSuite),
) -> List(SuiteRun) {
  append(existing, suites_to_suite_runs_with_override(config, suites, []))
}

/// `end_program`, typed as the result of `run`. It never returns.
@external(erlang, "dream_test_runner_ffi", "end_program")
fn stop_program_in_run(status: Int) -> RunReport

/// Whether this run is the outermost run in progress, and so reads the
/// command line. The outermost run must call `finish_outermost_run`.
@external(erlang, "dream_test_runner_ffi", "start_outermost_run")
fn start_outermost_run() -> Bool

/// End the outermost run, when `outermost` is `True`.
@external(erlang, "dream_test_runner_ffi", "finish_outermost_run")
fn handle_outermost_run(outermost: Bool) -> Nil

/// The arguments after `--` of `gleam test -- ...`: the plain arguments
/// of the BEAM.
@external(erlang, "dream_test_runner_ffi", "command_line_arguments")
fn command_line_arguments() -> List(String)

/// Ask the BEAM to stop with `status`, then wait until the BEAM stops.
/// Never returns.
@external(erlang, "dream_test_runner_ffi", "end_program")
fn stop_program(status: Int) -> Nil

fn start_progress(
  progress_reporter0: Option(ProgressReporter),
  completed0: Int,
  total: Int,
  output: Output,
) -> Int {
  case progress_reporter0 {
    None -> completed0
    Some(set_progress_reporter) -> {
      save_progress_event(
        set_progress_reporter,
        RunStartedProgress(total: total),
        output,
      )
      completed0
    }
  }
}

fn save_final_progress(
  progress_reporter0: Option(ProgressReporter),
  completed2: Int,
  total: Int,
  counts: Counts,
  output: Output,
) -> Nil {
  case progress_reporter0 {
    None -> Nil
    Some(set_progress_reporter) ->
      save_progress_event(
        set_progress_reporter,
        RunFinishedProgress(
          completed: completed2,
          total: total,
          teardown_failed: counts.teardown_failed,
          setup_stopped: counts.setup_stopped,
        ),
        output,
      )
  }
}

fn get_common_source(
  value: String,
  rest: List(types.TestInfo),
) -> Option(String) {
  case has_matching_sources(value, rest) {
    True -> Some(value)
    False -> None
  }
}

fn is_stop_required(
  should_exit: Bool,
  report: RunReport,
  coverage_succeeded: Bool,
) -> Bool {
  should_exit && has_run_failure(report, coverage_succeeded)
}

fn has_run_failure(report: RunReport, coverage_succeeded: Bool) -> Bool {
  failed(report) || !coverage_succeeded
}

fn save_measured_coverage(
  report: CoverageReport,
  config: CoverageConfig,
  output: Output,
  outcome: RunOutcome,
) -> Bool {
  get_output_out(output)(coverage_reporter.render(
    report: report,
    config: config,
  ))
  let total_met =
    save_minimum_result(
      coverage.validate_minimum(config: config, report: report),
      output,
      outcome,
    )
  let each_file_met =
    save_minimum_result(
      coverage.validate_minimum_per_file(config: config, report: report),
      output,
      outcome,
    )
  total_met && each_file_met
}

fn save_report_text(output: Output, text: String) -> List(ReporterCrash) {
  output.out(text)
  []
}
