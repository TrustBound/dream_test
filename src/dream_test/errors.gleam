//// Map Dream Test failures to Dream Errors 2 at an application boundary.
//// Each conversion preserves the typed cause for callers that need to inspect it.

import dream_errors.{Conflict, Failed, Invalid, NotFound, Timeout, Unavailable}
import dream_test/coverage.{
  type CoverageError, CompilerNotLoaded, EverySourceFileExcluded,
  ExcludeMatchedNothing, ExcludeWithoutReason, IgnoreEndWithoutStart,
  IgnoreFunctionWithoutFunction, IgnoreLineWithoutCode,
  IgnoreMarkerWithoutReason, IgnoreStartWithoutEnd, InvalidEnvironmentValue,
  InvalidMinimumPercent, InvalidMinimumPercentPerFile, LcovSourceNotFound,
  MalformedLcov, ModuleAlreadyMeasured, NativeCoverageUnsupported,
  NestedIgnoreStart, NoLcovFilesMatched, NoSourceFiles, SessionAlreadyFinished,
  SourceDirectoryNotFound, SourceDirectoryOutsideSourceRoot,
}
import dream_test/discover.{type DiscoveryError, format_discovery_error}
import dream_test/file.{
  type FileError, FileSystemError, IsDirectory, NoSpace, PermissionDenied,
  error_to_string,
}
import dream_test/gherkin/parser.{
  type FeatureFileError, type ParseError, InvalidFeatureFile,
  InvalidFeatureFilePattern, NoMatchingFeatureFiles, UnreadableFeatureFile,
  feature_file_error_to_string, parse_error_to_string,
}
import dream_test/gherkin/step_trie.{
  type DefinitionError, format_definition_error,
}
import dream_test/gherkin/steps.{
  type StepError, InvalidDefinitions, MissingCapture, UndefinedStep,
  WrongCapture, format_step_error,
}
import dream_test/gherkin/types.{type PhaseError, keyword_to_string}
import dream_test/process.{type PollError, format_start_error}
import dream_test/reporters/coverage.{format_coverage_error} as _
import dream_test/sandbox.{type SandboxError, format_sandbox_error}
import dream_test/selection.{type SelectionError, format_selection_error}
import dream_test/vm.{
  type VmError, InputNotPortable, NoReport, NotANamedFunction, NotPublic,
  TimedOut, UnsupportedPlatform, format_error,
}
import gleam/otp/actor.{type StartError, InitExited, InitFailed, InitTimeout}

/// Report the coverage failure with its original settings, source paths and any file error.
///
/// ## Example
///
/// ### Preserve the cause of a coverage error <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/errors/coverage_error_to_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_errors.{NotFound}
/// import dream_test/coverage.{SourceDirectoryNotFound}
/// import dream_test/errors.{coverage_error_to_error}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/reporters/coverage.{format_coverage_error} as _
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("CoverageError", [
///     it("preserves SourceDirectoryNotFound as the cause", fn() {
///       // Arrange
///       let cause = SourceDirectoryNotFound("src/gone")
///       // Act
///       let mapped = coverage_error_to_error(cause)
///       // Assert
///       mapped
///       |> should
///       |> match_equal(NotFound(format_coverage_error(cause), cause))
///       |> require_match(
///         "expected NotFound with the original SourceDirectoryNotFound cause",
///       )
///     }),
///   ])
/// }
/// ```
pub fn coverage_error_to_error(
  cause: CoverageError,
) -> dream_errors.Error(CoverageError) {
  let message = format_coverage_error(cause)
  map_coverage_error(cause, message)
}

/// Keep the failed path and distinguish missing files from storage failures.
///
/// ## Example
///
/// ### Preserve the cause of a file error <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/errors/file_error_to_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_errors.{NotFound}
/// import dream_test/errors.{file_error_to_error}
/// import dream_test/file.{error_to_string}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("FileError", [
///     it("preserves file.NotFound as the cause", fn() {
///       // Arrange
///       let cause = file.NotFound("fixture")
///       // Act
///       let mapped = file_error_to_error(cause)
///       // Assert
///       mapped
///       |> should
///       |> match_equal(NotFound(error_to_string(cause), cause))
///       |> require_match(
///         "expected NotFound with the original file.NotFound cause",
///       )
///     }),
///   ])
/// }
/// ```
pub fn file_error_to_error(cause: FileError) -> dream_errors.Error(FileError) {
  let message = error_to_string(cause)
  map_file_error(cause, message)
}

/// Keep the child process output on timeouts and abnormal exits.
///
/// ## Example
///
/// ### Preserve the cause of a vm error <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/errors/vm_error_to_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_errors.{Timeout}
/// import dream_test/errors.{vm_error_to_error}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/unit.{describe, it}
/// import dream_test/vm.{TimedOut, format_error}
///
/// pub fn tests() {
///   describe("VmError", [
///     it("preserves TimedOut as the cause", fn() {
///       // Arrange
///       let cause = TimedOut(5, "out", "err")
///       // Act
///       let mapped = vm_error_to_error(cause)
///       // Assert
///       mapped
///       |> should
///       |> match_equal(Timeout(format_error(cause), cause))
///       |> require_match("expected Timeout with the original TimedOut cause")
///     }),
///   ])
/// }
/// ```
pub fn vm_error_to_error(cause: VmError) -> dream_errors.Error(VmError) {
  let message = format_error(cause)
  map_vm_error(cause, message)
}

/// Keep all the discovery diagnostics, in the order of the supplied patterns.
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
pub fn discovery_error_to_error(
  cause: DiscoveryError,
) -> dream_errors.Error(DiscoveryError) {
  let message = format_discovery_error(cause)
  Failed(message, cause)
}

/// Preserve the crash details or the setup process exit reason.
///
/// ## Example
///
/// ### Preserve the cause of a sandbox error <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/errors/sandbox_error_to_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_errors.{Failed}
/// import dream_test/errors.{sandbox_error_to_error}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/sandbox.{SetupExited, format_sandbox_error}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("SandboxError", [
///     it("preserves SetupExited as the cause", fn() {
///       // Arrange
///       let cause = SetupExited("shutdown")
///       // Act
///       let mapped = sandbox_error_to_error(cause)
///       // Assert
///       mapped
///       |> should
///       |> match_equal(Failed(format_sandbox_error(cause), cause))
///       |> require_match("expected Failed with the original SetupExited cause")
///     }),
///   ])
/// }
/// ```
pub fn sandbox_error_to_error(
  cause: SandboxError,
) -> dream_errors.Error(SandboxError) {
  let message = format_sandbox_error(cause)
  Failed(message, cause)
}

/// Treat an invalid test selector as input the caller can correct.
///
/// ## Example
///
/// ### Preserve the cause of a selection error <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/errors/selection_error_to_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_errors.{Invalid}
/// import dream_test/errors.{selection_error_to_error}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/selection.{MissingArgument, format_selection_error}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("SelectionError", [
///     it("preserves MissingArgument as the cause", fn() {
///       // Arrange
///       let cause = MissingArgument
///       // Act
///       let mapped = selection_error_to_error(cause)
///       // Assert
///       mapped
///       |> should
///       |> match_equal(Invalid(format_selection_error(cause), cause))
///       |> require_match(
///         "expected Invalid with the original MissingArgument cause",
///       )
///     }),
///   ])
/// }
/// ```
pub fn selection_error_to_error(
  cause: SelectionError,
) -> dream_errors.Error(SelectionError) {
  let message = format_selection_error(cause)
  Invalid(message, cause)
}

/// Identify the keyword that needs a previous step.
///
/// ## Example
///
/// ### Preserve the cause of a phase error <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/errors/phase_error_to_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_errors.{Invalid}
/// import dream_test/errors.{phase_error_to_error}
/// import dream_test/gherkin/types.{And, MissingPhase, keyword_to_string}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("PhaseError", [
///     it("preserves MissingPhase as the cause", fn() {
///       // Arrange
///       let cause = MissingPhase(And)
///       // Act
///       let mapped = phase_error_to_error(cause)
///       // Assert
///       mapped
///       |> should
///       |> match_equal(Invalid(
///         keyword_to_string(cause.keyword) <> " needs a previous step",
///         cause,
///       ))
///       |> require_match("expected Invalid with the original MissingPhase cause")
///     }),
///   ])
/// }
/// ```
pub fn phase_error_to_error(
  cause: PhaseError,
) -> dream_errors.Error(PhaseError) {
  let message = keyword_to_string(cause.keyword) <> " needs a previous step"
  Invalid(message, cause)
}

/// A step definition conflicts with an existing pattern in the same phase.
///
/// ## Example
///
/// ### Preserve the cause of a definition error <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/errors/definition_error_to_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_errors.{Conflict}
/// import dream_test/errors.{definition_error_to_error}
/// import dream_test/gherkin/step_trie.{
///   DuplicateDefinition, format_definition_error,
/// }
/// import dream_test/gherkin/types.{GivenPhase}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("DefinitionError", [
///     it("preserves DuplicateDefinition as the cause", fn() {
///       // Arrange
///       let cause = DuplicateDefinition(GivenPhase, "a shop")
///       // Act
///       let mapped = definition_error_to_error(cause)
///       // Assert
///       mapped
///       |> should
///       |> match_equal(Conflict(format_definition_error(cause), cause))
///       |> require_match(
///         "expected Conflict with the original DuplicateDefinition cause",
///       )
///     }),
///   ])
/// }
/// ```
pub fn definition_error_to_error(
  cause: DefinitionError,
) -> dream_errors.Error(DefinitionError) {
  let message = format_definition_error(cause)
  Conflict(message, cause)
}

/// Distinguish duplicate definitions and undefined steps from invalid capture requests.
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
pub fn step_error_to_error(cause: StepError) -> dream_errors.Error(StepError) {
  let message = format_step_error(cause)
  map_step_error(cause, message)
}

/// Keep the source line and the exact Gherkin syntax problem.
///
/// ## Example
///
/// ### Preserve the cause of a parse error <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/errors/parse_error_to_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_errors.{Invalid}
/// import dream_test/errors.{parse_error_to_error}
/// import dream_test/gherkin/parser.{
///   MissingFeature, ParseError, parse_error_to_string,
/// }
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("ParseError", [
///     it("preserves ParseError as the cause", fn() {
///       // Arrange
///       let cause = ParseError(1, MissingFeature)
///       // Act
///       let mapped = parse_error_to_error(cause)
///       // Assert
///       mapped
///       |> should
///       |> match_equal(Invalid(parse_error_to_string(cause), cause))
///       |> require_match("expected Invalid with the original ParseError cause")
///     }),
///   ])
/// }
/// ```
pub fn parse_error_to_error(
  cause: ParseError,
) -> dream_errors.Error(ParseError) {
  let message = parse_error_to_string(cause)
  Invalid(message, cause)
}

/// Include the feature path and any underlying parse or file error.
///
/// ## Example
///
/// ### Preserve the cause of a feature file error <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/errors/feature_file_error_to_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_errors.{NotFound}
/// import dream_test/errors.{feature_file_error_to_error}
/// import dream_test/gherkin/parser.{
///   NoMatchingFeatureFiles, feature_file_error_to_string,
/// }
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("FeatureFileError", [
///     it("preserves NoMatchingFeatureFiles as the cause", fn() {
///       // Arrange
///       let cause = NoMatchingFeatureFiles("*.feature")
///       // Act
///       let mapped = feature_file_error_to_error(cause)
///       // Assert
///       mapped
///       |> should
///       |> match_equal(NotFound(feature_file_error_to_string(cause), cause))
///       |> require_match(
///         "expected NotFound with the original NoMatchingFeatureFiles cause",
///       )
///     }),
///   ])
/// }
/// ```
pub fn feature_file_error_to_error(
  cause: FeatureFileError,
) -> dream_errors.Error(FeatureFileError) {
  let message = feature_file_error_to_string(cause)
  map_feature_file_error(cause, message)
}

/// A timeout retains the last reason the check failed, if it ran.
///
/// ## Example
///
/// ### Preserve the cause of a poll error <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/errors/poll_error_to_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_errors.{Timeout}
/// import dream_test/errors.{poll_error_to_error}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{DeadlineReached}
/// import dream_test/unit.{describe, it}
/// import gleam/option.{Some}
///
/// pub fn tests() {
///   describe("PollError(reason)", [
///     it("preserves DeadlineReached as the cause", fn() {
///       // Arrange
///       let cause = DeadlineReached(Some("busy"))
///       // Act
///       let mapped = poll_error_to_error(cause)
///       // Assert
///       mapped
///       |> should
///       |> match_equal(Timeout("Polling deadline reached", cause))
///       |> require_match(
///         "expected Timeout with the original DeadlineReached cause",
///       )
///     }),
///   ])
/// }
/// ```
pub fn poll_error_to_error(
  cause: PollError(reason),
) -> dream_errors.Error(PollError(reason)) {
  let message = "Polling deadline reached"
  Timeout(message, cause)
}

/// Keep the actor initialization error, separating a timeout from a failed initializer.
///
/// ## Example
///
/// ### Preserve the cause of a start error <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/errors/start_error_to_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_errors.{Timeout}
/// import dream_test/errors.{start_error_to_error}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{format_start_error}
/// import dream_test/unit.{describe, it}
/// import gleam/otp/actor.{InitTimeout}
///
/// pub fn tests() {
///   describe("StartError", [
///     it("preserves InitTimeout as the cause", fn() {
///       // Arrange
///       let cause = InitTimeout
///       // Act
///       let mapped = start_error_to_error(cause)
///       // Assert
///       mapped
///       |> should
///       |> match_equal(Timeout(format_start_error(cause), cause))
///       |> require_match("expected Timeout with the original InitTimeout cause")
///     }),
///   ])
/// }
/// ```
pub fn start_error_to_error(
  cause: StartError,
) -> dream_errors.Error(StartError) {
  let message = format_start_error(cause)
  case cause {
    InitTimeout -> Timeout(message, cause)
    InitFailed(..) | InitExited(..) -> Failed(message, cause)
  }
}

fn map_coverage_error(
  cause: CoverageError,
  message: String,
) -> dream_errors.Error(CoverageError) {
  case cause {
    SourceDirectoryNotFound(..)
    | NoLcovFilesMatched(..)
    | LcovSourceNotFound(..) -> NotFound(message, cause)
    ModuleAlreadyMeasured(..) | SessionAlreadyFinished ->
      Conflict(message, cause)
    NativeCoverageUnsupported(..) | CompilerNotLoaded(..) ->
      Unavailable(message, cause)
    InvalidMinimumPercent(..)
    | InvalidMinimumPercentPerFile(..)
    | InvalidEnvironmentValue(..)
    | MalformedLcov(..)
    | SourceDirectoryOutsideSourceRoot(..)
    | NoSourceFiles(..)
    | ExcludeMatchedNothing(..)
    | EverySourceFileExcluded(..)
    | IgnoreStartWithoutEnd(..)
    | IgnoreEndWithoutStart(..)
    | NestedIgnoreStart(..)
    | IgnoreFunctionWithoutFunction(..)
    | IgnoreLineWithoutCode(..)
    | ExcludeWithoutReason(..)
    | IgnoreMarkerWithoutReason(..) -> Invalid(message, cause)
    _ -> Failed(message, cause)
  }
}

fn map_file_error(
  cause: FileError,
  message: String,
) -> dream_errors.Error(FileError) {
  case cause {
    file.NotFound(..) -> NotFound(message, cause)
    IsDirectory(..) -> Invalid(message, cause)
    NoSpace(..) -> Unavailable(message, cause)
    PermissionDenied(..) | FileSystemError(..) -> Failed(message, cause)
  }
}

fn map_vm_error(
  cause: VmError,
  message: String,
) -> dream_errors.Error(VmError) {
  case cause {
    TimedOut(..) -> Timeout(message, cause)
    UnsupportedPlatform(..) -> Unavailable(message, cause)
    NoReport(..) -> Failed(message, cause)
    NotANamedFunction(..) | NotPublic(..) | InputNotPortable(..) ->
      Invalid(message, cause)
  }
}

fn map_step_error(
  cause: StepError,
  message: String,
) -> dream_errors.Error(StepError) {
  case cause {
    InvalidDefinitions(..) -> Conflict(message, cause)
    UndefinedStep(..) -> NotFound(message, cause)
    MissingCapture(..) | WrongCapture(..) -> Invalid(message, cause)
  }
}

fn map_feature_file_error(
  cause: FeatureFileError,
  message: String,
) -> dream_errors.Error(FeatureFileError) {
  case cause {
    NoMatchingFeatureFiles(..) | UnreadableFeatureFile(file.NotFound(..)) ->
      NotFound(message, cause)
    UnreadableFeatureFile(..) -> Failed(message, cause)
    InvalidFeatureFile(..) | InvalidFeatureFilePattern(..) ->
      Invalid(message, cause)
  }
}
