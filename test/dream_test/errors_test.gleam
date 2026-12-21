//// Verify the classification and original cause for each conversion.

import dream_errors.{Conflict, Failed, Invalid, NotFound, Timeout, Unavailable}
import dream_test/coverage.{
  BelowMinimumPercent, InvalidMinimumPercent, NativeCoverageUnsupported,
  SessionAlreadyFinished, SourceDirectoryNotFound,
}
import dream_test/discover.{SearchFailed, format_discovery_error}
import dream_test/errors.{
  coverage_error_to_error, definition_error_to_error, discovery_error_to_error,
  feature_file_error_to_error, file_error_to_error, parse_error_to_error,
  phase_error_to_error, poll_error_to_error, sandbox_error_to_error,
  selection_error_to_error, start_error_to_error, step_error_to_error,
  vm_error_to_error,
}
import dream_test/file.{IsDirectory, NoSpace, PermissionDenied, error_to_string}
import dream_test/gherkin/parser.{
  InvalidFeatureFilePattern, MissingFeature, NoMatchingFeatureFiles, ParseError,
  UnreadableFeatureFile, feature_file_error_to_string, parse_error_to_string,
}
import dream_test/gherkin/step_trie.{
  DuplicateDefinition, format_definition_error,
}
import dream_test/gherkin/steps.{
  InvalidDefinitions, MissingCapture, UndefinedStep, format_step_error,
}
import dream_test/gherkin/types.{
  And, GivenPhase, MissingPhase, keyword_to_string,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/process.{DeadlineReached, format_start_error}
import dream_test/reporters/coverage.{format_coverage_error} as _
import dream_test/sandbox.{SetupExited, format_sandbox_error}
import dream_test/selection.{MissingArgument, format_selection_error}
import dream_test/unit.{describe, it}
import dream_test/vm.{
  NoReport, NotPublic, TimedOut, UnsupportedPlatform, format_error,
}
import gleam/option.{Some}
import gleam/otp/actor.{InitFailed, InitTimeout}

pub fn tests() {
  describe("Dream Errors 2", [
    it("keeps SourceDirectoryNotFound as the cause of NotFound", fn() {
      // Arrange
      let cause = SourceDirectoryNotFound("src/gone")
      // Act
      let mapped = coverage_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(NotFound(format_coverage_error(cause), cause))
      |> require_match(
        "expected NotFound with the original SourceDirectoryNotFound cause",
      )
    }),
    it("keeps SessionAlreadyFinished as the cause of Conflict", fn() {
      // Arrange
      let cause = SessionAlreadyFinished
      // Act
      let mapped = coverage_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Conflict(format_coverage_error(cause), cause))
      |> require_match(
        "expected Conflict with the original SessionAlreadyFinished cause",
      )
    }),
    it("keeps NativeCoverageUnsupported as the cause of Unavailable", fn() {
      // Arrange
      let cause = NativeCoverageUnsupported("26", "emu")
      // Act
      let mapped = coverage_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Unavailable(format_coverage_error(cause), cause))
      |> require_match(
        "expected Unavailable with the original NativeCoverageUnsupported cause",
      )
    }),
    it("keeps InvalidMinimumPercent as the cause of Invalid", fn() {
      // Arrange
      let cause = InvalidMinimumPercent(101.0)
      // Act
      let mapped = coverage_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Invalid(format_coverage_error(cause), cause))
      |> require_match(
        "expected Invalid with the original InvalidMinimumPercent cause",
      )
    }),
    it("keeps BelowMinimumPercent as the cause of Failed", fn() {
      // Arrange
      let cause = BelowMinimumPercent(1, 2, 100.0, 1)
      // Act
      let mapped = coverage_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Failed(format_coverage_error(cause), cause))
      |> require_match(
        "expected Failed with the original BelowMinimumPercent cause",
      )
    }),
    it("keeps file.NotFound as the cause of NotFound", fn() {
      // Arrange
      let cause = file.NotFound("fixture")
      // Act
      let mapped = file_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(NotFound(error_to_string(cause), cause))
      |> require_match(
        "expected NotFound with the original file.NotFound cause",
      )
    }),
    it("keeps IsDirectory as the cause of Invalid", fn() {
      // Arrange
      let cause = IsDirectory("tmp")
      // Act
      let mapped = file_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Invalid(error_to_string(cause), cause))
      |> require_match("expected Invalid with the original IsDirectory cause")
    }),
    it("keeps NoSpace as the cause of Unavailable", fn() {
      // Arrange
      let cause = NoSpace("tmp")
      // Act
      let mapped = file_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Unavailable(error_to_string(cause), cause))
      |> require_match("expected Unavailable with the original NoSpace cause")
    }),
    it("keeps PermissionDenied as the cause of Failed", fn() {
      // Arrange
      let cause = PermissionDenied("private")
      // Act
      let mapped = file_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Failed(error_to_string(cause), cause))
      |> require_match(
        "expected Failed with the original PermissionDenied cause",
      )
    }),
    it("keeps TimedOut as the cause of Timeout", fn() {
      // Arrange
      let cause = TimedOut(5, "out", "err")
      // Act
      let mapped = vm_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Timeout(format_error(cause), cause))
      |> require_match("expected Timeout with the original TimedOut cause")
    }),
    it("keeps UnsupportedPlatform as the cause of Unavailable", fn() {
      // Arrange
      let cause = UnsupportedPlatform("windows")
      // Act
      let mapped = vm_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Unavailable(format_error(cause), cause))
      |> require_match(
        "expected Unavailable with the original UnsupportedPlatform cause",
      )
    }),
    it("keeps NoReport as the cause of Failed", fn() {
      // Arrange
      let cause = NoReport(1, "", "failure")
      // Act
      let mapped = vm_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Failed(format_error(cause), cause))
      |> require_match("expected Failed with the original NoReport cause")
    }),
    it("keeps NotPublic as the cause of Invalid", fn() {
      // Arrange
      let cause = NotPublic("shop", "run")
      // Act
      let mapped = vm_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Invalid(format_error(cause), cause))
      |> require_match("expected Invalid with the original NotPublic cause")
    }),
    it("keeps SearchFailed as the cause of Failed", fn() {
      // Arrange
      let cause = SearchFailed(["first", "second"])
      // Act
      let mapped = discovery_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Failed(format_discovery_error(cause), cause))
      |> require_match("expected Failed with the original SearchFailed cause")
    }),
    it("keeps SetupExited as the cause of Failed", fn() {
      // Arrange
      let cause = SetupExited("shutdown")
      // Act
      let mapped = sandbox_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Failed(format_sandbox_error(cause), cause))
      |> require_match("expected Failed with the original SetupExited cause")
    }),
    it("keeps MissingArgument as the cause of Invalid", fn() {
      // Arrange
      let cause = MissingArgument
      // Act
      let mapped = selection_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Invalid(format_selection_error(cause), cause))
      |> require_match(
        "expected Invalid with the original MissingArgument cause",
      )
    }),
    it("keeps MissingPhase as the cause of Invalid", fn() {
      // Arrange
      let cause = MissingPhase(And)
      // Act
      let mapped = phase_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Invalid(
        keyword_to_string(cause.keyword) <> " needs a previous step",
        cause,
      ))
      |> require_match("expected Invalid with the original MissingPhase cause")
    }),
    it("keeps DuplicateDefinition as the cause of Conflict", fn() {
      // Arrange
      let cause = DuplicateDefinition(GivenPhase, "a shop")
      // Act
      let mapped = definition_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Conflict(format_definition_error(cause), cause))
      |> require_match(
        "expected Conflict with the original DuplicateDefinition cause",
      )
    }),
    it("keeps MissingCapture as the cause of Invalid", fn() {
      // Arrange
      let cause = MissingCapture(2, 1)
      // Act
      let mapped = step_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Invalid(format_step_error(cause), cause))
      |> require_match(
        "expected Invalid with the original MissingCapture cause",
      )
    }),
    it("keeps UndefinedStep as the cause of NotFound", fn() {
      // Arrange
      let cause = UndefinedStep(GivenPhase, "a shop")
      // Act
      let mapped = step_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(NotFound(format_step_error(cause), cause))
      |> require_match(
        "expected NotFound with the original UndefinedStep cause",
      )
    }),
    it("keeps InvalidDefinitions as the cause of Conflict", fn() {
      // Arrange
      let cause =
        InvalidDefinitions([DuplicateDefinition(GivenPhase, "a shop")])
      // Act
      let mapped = step_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Conflict(format_step_error(cause), cause))
      |> require_match(
        "expected Conflict with the original InvalidDefinitions cause",
      )
    }),
    it("keeps ParseError as the cause of Invalid", fn() {
      // Arrange
      let cause = ParseError(1, MissingFeature)
      // Act
      let mapped = parse_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Invalid(parse_error_to_string(cause), cause))
      |> require_match("expected Invalid with the original ParseError cause")
    }),
    it("keeps NoMatchingFeatureFiles as the cause of NotFound", fn() {
      // Arrange
      let cause = NoMatchingFeatureFiles("*.feature")
      // Act
      let mapped = feature_file_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(NotFound(feature_file_error_to_string(cause), cause))
      |> require_match(
        "expected NotFound with the original NoMatchingFeatureFiles cause",
      )
    }),
    it("keeps UnreadableFeatureFile as the cause of Failed", fn() {
      // Arrange
      let cause = UnreadableFeatureFile(PermissionDenied("private"))
      // Act
      let mapped = feature_file_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Failed(feature_file_error_to_string(cause), cause))
      |> require_match(
        "expected Failed with the original UnreadableFeatureFile cause",
      )
    }),
    it("keeps InvalidFeatureFilePattern as the cause of Invalid", fn() {
      // Arrange
      let cause = InvalidFeatureFilePattern("[", "unclosed")
      // Act
      let mapped = feature_file_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Invalid(feature_file_error_to_string(cause), cause))
      |> require_match(
        "expected Invalid with the original InvalidFeatureFilePattern cause",
      )
    }),
    it("keeps DeadlineReached as the cause of Timeout", fn() {
      // Arrange
      let cause = DeadlineReached(Some("busy"))
      // Act
      let mapped = poll_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Timeout("Polling deadline reached", cause))
      |> require_match(
        "expected Timeout with the original DeadlineReached cause",
      )
    }),
    it("keeps InitTimeout as the cause of Timeout", fn() {
      // Arrange
      let cause = InitTimeout
      // Act
      let mapped = start_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Timeout(format_start_error(cause), cause))
      |> require_match("expected Timeout with the original InitTimeout cause")
    }),
    it("keeps InitFailed as the cause of Failed", fn() {
      // Arrange
      let cause = InitFailed("offline")
      // Act
      let mapped = start_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Failed(format_start_error(cause), cause))
      |> require_match("expected Failed with the original InitFailed cause")
    }),
  ])
}
