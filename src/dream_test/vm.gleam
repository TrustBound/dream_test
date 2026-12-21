//// Run a function in a new BEAM, and check its exit code, stdout and
//// stderr.
////
//// Use it to test code that ends the BEAM, such as a command-line `main`
//// that calls `erlang:halt/1` with an exit code. `vm.run` starts a new
//// `erl` OS process with the code path of the test run, calls `main` there
//// with `input`, and waits for the process to end.
////
//// When a coverage run is active, the lines that run in the new BEAM count
//// in the same coverage report. Each measured module runs there as a copy
//// with the same lines. In the copy, a direct call to `erlang:halt` first
//// writes the line counts, then halts with the same exit code.
////
//// `vm.run` needs macOS or Linux. stdin is not available to `main`: the new
//// BEAM uses it to stop when the test asks it to, or when the test run ends.
////
//// ## Example
////
//// ### Check what main prints <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/vm/run.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/matchers.{match_equal, require_match, should}
//// import dream_test/suite.{type TestSuite}
//// import dream_test/unit.{describe, it}
//// import dream_test/vm.{format_error, new, run}
//// import gleam/io.{println}
//// import gleam/result.{map_error, try}
////
//// /// Runs in the new BEAM. `run` calls it by its name, so it is a public,
//// /// named function.
//// pub fn greet(name: String) -> Nil {
////   println("Hello, " <> name <> "!")
//// }
////
//// pub fn tests() -> TestSuite {
////   describe("greet", [
////     it("prints a greeting in a new BEAM", fn() {
////       // Act
////       use outcome <- try(
////         new()
////         |> run(main: greet, input: "Ada")
////         |> map_error(format_error),
////       )
////
////       // Assert
////       outcome.stdout
////       |> should
////       |> match_equal("Hello, Ada!\n")
////       |> require_match("expected the greeting on stdout")
////     }),
////   ])
//// }
//// ```
////
//// The guide "Test a program that ends the BEAM" shows a `main` that halts, its
//// exit code, and its coverage at 100%.

import gleam/int.{to_string}
import gleam/option.{type Option, None, Some}

/// The settings of a run in a new BEAM.
///
/// Create one with `vm.new`, then change it with `vm.arguments`,
/// `vm.environment`, `vm.directory` and `vm.set_timeout_ms`.
pub opaque type VmConfig {
  VmConfig(
    arguments: List(String),
    environment: List(#(String, String)),
    directory: Option(String),
    timeout_ms: Int,
  )
}

/// How a run in a new BEAM ended.
pub type VmOutcome {
  /// Keep the exit code and both output streams from the child runtime.
  VmOutcome(ending: Ending, exit_code: Int, stdout: String, stderr: String)
}

/// What ended the new BEAM.
pub type Ending {
  /// `main` returned. The exit code is 0.
  Returned
  /// The code called `erlang:halt`. The exit code is the one it gave.
  Halted
  /// `main` raised. The error is also on stderr. The exit code is 1.
  Crashed(reason: String)
}

/// Why a run in a new BEAM did not give a `VmOutcome`.
pub type VmError {
  /// `main` is an anonymous function or a closure. The new BEAM calls
  /// `main` by its name, so it must be a named, top-level function.
  NotANamedFunction(name: String)
  /// `main` is a private function. The new BEAM can call only a public
  /// function.
  NotPublic(module: String, function: String)
  /// `input` holds a process, reference, port or function. Those do not
  /// exist in the new BEAM.
  InputNotPortable(value: String)
  /// The new BEAM did not end within the timeout. Its lines that ran
  /// before the timeout still count.
  TimedOut(timeout_ms: Int, stdout: String, stderr: String)
  /// A coverage run is active, and the new BEAM ended without writing its
  /// line counts. A halt in a module that is not measured, a halt through
  /// `apply` or `init:stop`, or a kill by the OS ends it this way.
  NoReport(exit_code: Int, stdout: String, stderr: String)
  /// `vm.run` needs macOS or Linux.
  UnsupportedPlatform(os: String)
}

/// The default settings of a run in a new BEAM.
///
/// - Arguments: none
/// - Environment: the environment of the test run
/// - Directory: the working directory of the test run
/// - Timeout: 30 seconds
///
/// ## Returns
///
/// The settings.
///
/// ## Example
///
/// ### The default settings <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/vm/new.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/vm.{type VmConfig, new}
///
/// pub fn default_settings() -> VmConfig {
///   new()
/// }
/// ```
pub fn new() -> VmConfig {
  VmConfig(arguments: [], environment: [], directory: None, timeout_ms: 30_000)
}

/// Set the command-line arguments of the new BEAM. `main` reads them as the
/// plain arguments (`init:get_plain_arguments/0`), as a program run from a
/// shell does.
///
/// ## Parameters
///
/// - `config`: the settings to change
/// - `arguments`: the arguments, in order
///
/// ## Returns
///
/// The updated settings.
///
/// ## Example
///
/// ### Run a command with two arguments <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/vm/arguments.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/vm.{type VmConfig, arguments, new}
///
/// pub fn greet_ada() -> VmConfig {
///   new()
///   |> arguments(["greet", "Ada"])
/// }
/// ```
pub fn arguments(
  config config: VmConfig,
  arguments arguments: List(String),
) -> VmConfig {
  VmConfig(..config, arguments: arguments)
}

/// Add environment variables to the environment of the test run, for the
/// new BEAM.
///
/// ## Parameters
///
/// - `config`: the settings to change
/// - `variables`: the names and values to add
///
/// ## Returns
///
/// The updated settings.
///
/// ## Example
///
/// ### Give the new BEAM a database URL <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/vm/environment.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/vm.{type VmConfig, environment, new}
///
/// pub fn with_a_database_url() -> VmConfig {
///   new()
///   |> environment([#("DATABASE_URL", "postgres://localhost:5432/app_test")])
/// }
/// ```
pub fn environment(
  config config: VmConfig,
  variables variables: List(#(String, String)),
) -> VmConfig {
  VmConfig(..config, environment: variables)
}

/// Set the working directory of the new BEAM.
///
/// ## Parameters
///
/// - `config`: the settings to change
/// - `path`: the directory, absolute or relative to the working directory
///   of the test run
///
/// ## Returns
///
/// The updated settings.
///
/// ## Example
///
/// ### Run in another folder <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/vm/directory.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/vm.{type VmConfig, directory, new}
///
/// pub fn in_the_fixtures_folder() -> VmConfig {
///   new()
///   |> directory("test/fixtures")
/// }
/// ```
pub fn directory(config config: VmConfig, path path: String) -> VmConfig {
  VmConfig(..config, directory: Some(path))
}

/// Set how long the new BEAM can run. At the timeout, the new BEAM writes
/// its line counts and halts, and `vm.run` returns `TimedOut`. Give the
/// test itself a longer timeout.
///
/// ## Parameters
///
/// - `config`: the settings to change
/// - `timeout_ms`: the time in milliseconds
///
/// ## Returns
///
/// The updated settings.
///
/// ## Example
///
/// ### Allow one minute <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/vm/timeout_ms.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/vm.{type VmConfig, new, set_timeout_ms}
///
/// pub fn with_one_minute() -> VmConfig {
///   new()
///   |> set_timeout_ms(60_000)
/// }
/// ```
pub fn set_timeout_ms(
  config config: VmConfig,
  timeout_ms timeout_ms: Int,
) -> VmConfig {
  VmConfig(..config, timeout_ms: timeout_ms)
}

/// Run `main(input)` in a new BEAM and wait for it to end.
///
/// The new BEAM has the code path of the test run. When a coverage run is
/// active, the lines that run there count in its report, the line of a
/// direct `erlang:halt` call too.
///
/// ## Parameters
///
/// - `config`: the settings, from `vm.new`
/// - `main`: a public, named function. The value it returns is not used.
/// - `input`: the value for `main`. It must not hold a process, reference,
///   port or function.
///
/// ## Returns
///
/// `Ok(VmOutcome)` with the ending, the exit code, stdout and stderr, or a
/// `VmError`.
///
/// ## Example
///
/// ### Check what main prints <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/vm/run.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/suite.{type TestSuite}
/// import dream_test/unit.{describe, it}
/// import dream_test/vm.{format_error, new, run}
/// import gleam/io.{println}
/// import gleam/result.{map_error, try}
///
/// /// Runs in the new BEAM. `run` calls it by its name, so it is a public,
/// /// named function.
/// pub fn greet(name: String) -> Nil {
///   println("Hello, " <> name <> "!")
/// }
///
/// pub fn tests() -> TestSuite {
///   describe("greet", [
///     it("prints a greeting in a new BEAM", fn() {
///       // Act
///       use outcome <- try(
///         new()
///         |> run(main: greet, input: "Ada")
///         |> map_error(format_error),
///       )
///
///       // Assert
///       outcome.stdout
///       |> should
///       |> match_equal("Hello, Ada!\n")
///       |> require_match("expected the greeting on stdout")
///     }),
///   ])
/// }
/// ```
@external(erlang, "dream_test_vm_ffi", "run")
pub fn run(
  config config: VmConfig,
  main main: fn(input) -> a,
  input input: input,
) -> Result(VmOutcome, VmError)

/// A message that says what went wrong and what to do.
///
/// ## Parameters
///
/// - `error`: the error from `vm.run`
///
/// ## Returns
///
/// The message. `TimedOut` and `NoReport` end with the stdout and stderr of
/// the new BEAM.
///
/// ## Example
///
/// ### Explain an error <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/vm/format_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/vm.{NotPublic, format_error}
///
/// pub fn explain_a_private_main() -> String {
///   format_error(NotPublic(module: "app@cli_test", function: "run_cli"))
/// }
/// ```
pub fn format_error(error error: VmError) -> String {
  case error {
    NotANamedFunction(name:) ->
      "vm.run needs a public, named function as main, not the anonymous function "
      <> name
      <> ". Move the body into a pub fn and pass that function."
    NotPublic(module:, function:) ->
      "vm.run cannot call "
      <> module
      <> "."
      <> function
      <> " because it is private. Make it a pub fn."
    InputNotPortable(value:) ->
      "vm.run cannot send the input to the new BEAM, because it holds "
      <> value
      <> ". Send data, and create processes and connections in main."
    TimedOut(timeout_ms:, stdout:, stderr:) ->
      "The new BEAM did not end within "
      <> to_string(timeout_ms)
      <> " ms. Set a longer vm.timeout_ms, or check main for a wait that does not end."
      <> output(stdout, stderr)
    NoReport(exit_code:, stdout:, stderr:) ->
      "The new BEAM ended with exit code "
      <> to_string(exit_code)
      <> " and did not write its line counts. Halt with a direct call to erlang:halt in a measured module."
      <> output(stdout, stderr)
    UnsupportedPlatform(os:) ->
      "vm.run needs macOS or Linux. This OS is " <> os <> "."
  }
}

fn output(stdout: String, stderr: String) -> String {
  "\nstdout:\n" <> stdout <> "\nstderr:\n" <> stderr
}
