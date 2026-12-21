//// Snapshot matchers for dream_test.
////
//// Snapshot testing compares output against a stored “golden” file.
////
//// - On first run (missing snapshot), the snapshot is created and the test passes.
//// - On later runs, the output is compared against the file; differences fail.
////
//// Snapshot tests are useful when the output is large or awkward to specify by
//// hand (rendered HTML, JSON, error messages, logs, etc.).
////
//// ## Example
////
//// ### Compare a string with a snapshot file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/snapshot/match_snapshot.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/matchers.{match_snapshot, require_match, should}
//// import dream_test/types.{type AssertionResult}
////
//// pub fn hello_matches_snapshot() -> Result(AssertionResult, String) {
////   let path = "./build/doc_examples/match_snapshot_example.snap"
////   "hello"
////   |> should
////   |> match_snapshot(path)
////   |> require_match("expected snapshot match")
//// }
//// ```

import dream_test/file.{
  type FileError, NotFound, delete, delete_files_matching, error_to_string, read,
  write,
}
import dream_test/types.{
  type MatchResult, AssertionFailure, MatchFailed, MatchOk, SnapshotFailure,
}
import gleam/list.{reverse}
import gleam/option.{Some}
import gleam/string.{inspect, join, to_graphemes}

// =============================================================================
// Public API - Matchers
// =============================================================================

/// Assert that a string value matches the content of a snapshot file.
///
/// This is the primary snapshot matcher. Use it when you have string output
/// (JSON, HTML, plain text, etc.) that you want to compare against a snapshot.
///
/// ## Behavior
///
/// - **Snapshot doesn't exist**: Creates it and the test **passes**
/// - **Snapshot exists and matches**: Test **passes**
/// - **Snapshot exists but differs**: Test **fails**. The failure holds
///   the two texts it compared, with no newlines at their ends, and the
///   reporters show a line diff of them when either has more than one line
///
/// ## Parameters
///
/// - `value_or_result` - The `MatchResult(String)` from the assertion chain
/// - `snapshot_path` - Path to the snapshot file (will be created if missing)
///
/// ## Example
///
/// ### Compare a string with a snapshot file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/snapshot/match_snapshot.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_snapshot, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn hello_matches_snapshot() -> Result(AssertionResult, String) {
///   let path = "./build/doc_examples/match_snapshot_example.snap"
///   "hello"
///   |> should
///   |> match_snapshot(path)
///   |> require_match("expected snapshot match")
/// }
/// ```
///
/// ## Returns
///
/// A `MatchResult(String)`:
/// - On success, preserves the original string for further chaining.
/// - On failure, the chain becomes failed and later matchers are skipped.
///
pub fn match_snapshot(
  value_or_result value_or_result: MatchResult(String),
  snapshot_path snapshot_path: String,
) -> MatchResult(String) {
  case value_or_result {
    MatchFailed(failure) -> MatchFailed(failure)
    MatchOk(actual) -> validate_snapshot(actual, snapshot_path)
  }
}

/// Assert that any value matches a snapshot when serialized.
///
/// Use this when testing complex data structures that aren't strings.
/// The value is converted to a string using `string.inspect`, which
/// produces Gleam's debug representation.
///
/// ## When to Use This
///
/// - Testing return values of functions (records, tuples, lists)
/// - Comparing parsed AST structures
/// - Verifying complex state after operations
///
/// ## Parameters
///
/// - `value_or_result` - The `MatchResult(value)` from the assertion chain
/// - `snapshot_path` - Path to the snapshot file
///
/// ## Example
///
/// ### Compare any value with a snapshot file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/snapshot/match_snapshot_inspect.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_snapshot_inspect, require_match, should}
/// import dream_test/types.{type AssertionResult}
/// import gleam/option.{Some}
///
/// pub fn some_one_matches_snapshot() -> Result(AssertionResult, String) {
///   let path = "./build/doc_examples/match_snapshot_inspect_example.snap"
///   Some(1)
///   |> should
///   |> match_snapshot_inspect(path)
///   |> require_match("expected inspect snapshot match")
/// }
/// ```
///
/// ## Returns
///
/// A `MatchResult(value)`:
/// - On success, preserves the original value for further chaining.
/// - On failure, the chain becomes failed and later matchers are skipped.
///
pub fn match_snapshot_inspect(
  value_or_result value_or_result: MatchResult(value),
  snapshot_path snapshot_path: String,
) -> MatchResult(value) {
  case value_or_result {
    MatchFailed(failure) -> MatchFailed(failure)
    MatchOk(value) -> validate_snapshot_inspect(value, snapshot_path)
  }
}

// =============================================================================
// Public API - Utilities
// =============================================================================

/// Delete a snapshot file to force regeneration.
///
/// Use this to programmatically clear a snapshot. The next test run will
/// create a fresh snapshot with the current output.
///
/// ## Parameters
///
/// - `snapshot_path` - Path to the snapshot file to delete
///
/// ## Returns
///
/// - `Ok(Nil)` - Snapshot was deleted (or didn't exist)
/// - `Error(FileError)` with the failed path and cause
///
/// ## Example
///
/// ### Delete one snapshot file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/snapshot/clear_snapshot.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/file.{error_to_string, write}
/// import dream_test/matchers.{delete_snapshot, match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult}
/// import gleam/result.{map_error, try}
///
/// pub fn clear_snapshot_deletes_file() -> Result(AssertionResult, String) {
///   let path = "./build/doc_examples/clear_snapshot_example.snap"
///
///   // Setup: create a snapshot file (no assertions during setup)
///   use _ <- try(write(path, "hello") |> map_error(error_to_string))
///
///   delete_snapshot(path)
///   |> should
///   |> match_equal(Ok(Nil))
///   |> require_match("expected clear_snapshot to succeed")
/// }
/// ```
///
pub fn delete_snapshot(snapshot_path: String) -> Result(Nil, FileError) {
  delete(snapshot_path)
}

/// Delete all `.snap` files in a directory.
///
/// Clears all snapshot files in the given directory (non-recursively).
/// Useful for resetting all snapshots before a major refactor.
///
/// ## Parameters
///
/// - `directory` - Path to the directory containing snapshots
///
/// ## Returns
///
/// - `Ok(Int)` - Number of snapshot files deleted
/// - `Error(FileError)` with the failed path and cause
///
/// ## Example
///
/// ### Delete all snapshot files in a directory <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/snapshot/clear_snapshots_in_directory.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/file.{error_to_string, write}
/// import dream_test/matchers.{
///   delete_snapshots_in_directory, match_equal, require_match, should,
/// }
/// import dream_test/types.{type AssertionResult}
/// import gleam/result.{map_error, try}
///
/// pub fn clear_two_snapshots() -> Result(AssertionResult, String) {
///   let directory = "./build/doc_examples/clear_snapshots_in_directory_example"
///   let first_snapshot = directory <> "/a.snap"
///   let second_snapshot = directory <> "/b.snap"
///
///   // Setup: create two snapshot files (no assertions during setup)
///   use _ <- try(write(first_snapshot, "a") |> map_error(error_to_string))
///   use _ <- try(write(second_snapshot, "b") |> map_error(error_to_string))
///
///   delete_snapshots_in_directory(directory)
///   |> should
///   |> match_equal(Ok(2))
///   |> require_match("expected two deleted snapshots")
/// }
/// ```
///
pub fn delete_snapshots_in_directory(
  directory: String,
) -> Result(Int, FileError) {
  delete_files_matching(directory, ".snap")
}

// =============================================================================
// Internal Implementation
// =============================================================================

fn validate_snapshot(
  actual: String,
  snapshot_path: String,
) -> MatchResult(String) {
  case read(snapshot_path) {
    Ok(expected) ->
      compare_snapshot(
        actual,
        format_snapshot_expected(expected),
        snapshot_path,
      )
    Error(NotFound(_)) -> create_snapshot(actual, snapshot_path)
    Error(error) -> build_read_error_failure(snapshot_path, error)
  }
}

fn format_snapshot_expected(expected: String) -> String {
  expected
  |> to_graphemes
  |> reverse
  |> trim_trailing_newlines
  |> reverse
  |> join("")
}

fn trim_trailing_newlines(graphemes_reversed: List(String)) -> List(String) {
  // "\r\n" is one grapheme, so it needs its own branch.
  case graphemes_reversed {
    ["\r\n", ..rest] -> trim_trailing_newlines(rest)
    ["\n", ..rest] -> trim_trailing_newlines(rest)
    ["\r", ..rest] -> trim_trailing_newlines(rest)
    other -> other
  }
}

fn compare_snapshot(
  actual: String,
  expected: String,
  snapshot_path: String,
) -> MatchResult(String) {
  // Normalize both sides so trailing newlines in either the snapshot file
  // or the produced output don't create noisy, meaningless mismatches. The
  // failure holds the two texts that were compared, so its diff shows no
  // trailing newline difference that the comparison ignores.
  let normalized_actual = format_snapshot_expected(actual)
  case normalized_actual == expected {
    True -> MatchOk(actual)
    False -> build_mismatch_failure(normalized_actual, expected, snapshot_path)
  }
}

fn build_mismatch_failure(
  actual: String,
  expected: String,
  snapshot_path: String,
) -> MatchResult(String) {
  let payload =
    SnapshotFailure(
      actual: actual,
      expected: expected,
      snapshot_path: snapshot_path,
      is_missing: False,
    )
  MatchFailed(AssertionFailure(
    operator: "match_snapshot",
    message: "",
    payload: Some(payload),
  ))
}

fn build_read_error_failure(
  snapshot_path: String,
  error: FileError,
) -> MatchResult(String) {
  let payload =
    SnapshotFailure(
      actual: "",
      expected: "",
      snapshot_path: snapshot_path,
      is_missing: True,
    )
  MatchFailed(AssertionFailure(
    operator: "match_snapshot",
    message: "Failed to read snapshot: " <> error_to_string(error),
    payload: Some(payload),
  ))
}

fn create_snapshot(
  actual: String,
  snapshot_path: String,
) -> MatchResult(String) {
  case write(snapshot_path, actual) {
    Ok(Nil) -> MatchOk(actual)
    Error(error) -> build_write_failure(snapshot_path, error)
  }
}

fn build_write_failure(
  snapshot_path: String,
  error: FileError,
) -> MatchResult(String) {
  let payload =
    SnapshotFailure(
      actual: "",
      expected: "",
      snapshot_path: snapshot_path,
      is_missing: True,
    )
  MatchFailed(AssertionFailure(
    operator: "match_snapshot",
    message: "Failed to write snapshot: " <> error_to_string(error),
    payload: Some(payload),
  ))
}

fn validate_snapshot_inspect(
  value: value,
  snapshot_path: String,
) -> MatchResult(value) {
  let serialized = inspect(value)
  match_serialized_snapshot(value, serialized, snapshot_path)
}

fn compare_snapshot_inspect(
  value: value,
  serialized: String,
  expected: String,
  snapshot_path: String,
) -> MatchResult(value) {
  case serialized == expected {
    True -> MatchOk(value)
    False -> build_mismatch_failure_inspect(serialized, expected, snapshot_path)
  }
}

fn build_mismatch_failure_inspect(
  actual: String,
  expected: String,
  snapshot_path: String,
) -> MatchResult(value) {
  let payload =
    SnapshotFailure(
      actual: actual,
      expected: expected,
      snapshot_path: snapshot_path,
      is_missing: False,
    )
  MatchFailed(AssertionFailure(
    operator: "match_snapshot_inspect",
    message: "",
    payload: Some(payload),
  ))
}

fn build_read_error_failure_inspect(
  snapshot_path: String,
  error: FileError,
) -> MatchResult(value) {
  let payload =
    SnapshotFailure(
      actual: "",
      expected: "",
      snapshot_path: snapshot_path,
      is_missing: True,
    )
  MatchFailed(AssertionFailure(
    operator: "match_snapshot_inspect",
    message: "Failed to read snapshot: " <> error_to_string(error),
    payload: Some(payload),
  ))
}

fn create_snapshot_inspect(
  value: value,
  serialized: String,
  snapshot_path: String,
) -> MatchResult(value) {
  case write(snapshot_path, serialized) {
    Ok(Nil) -> MatchOk(value)
    Error(error) -> build_write_failure_inspect(snapshot_path, error)
  }
}

fn build_write_failure_inspect(
  snapshot_path: String,
  error: FileError,
) -> MatchResult(value) {
  let payload =
    SnapshotFailure(
      actual: "",
      expected: "",
      snapshot_path: snapshot_path,
      is_missing: True,
    )
  MatchFailed(AssertionFailure(
    operator: "match_snapshot_inspect",
    message: "Failed to write snapshot: " <> error_to_string(error),
    payload: Some(payload),
  ))
}

fn match_serialized_snapshot(
  value: value,
  serialized: String,
  snapshot_path: String,
) -> MatchResult(value) {
  case read(snapshot_path) {
    Ok(expected) ->
      compare_snapshot_inspect(
        value,
        serialized,
        format_snapshot_expected(expected),
        snapshot_path,
      )
    Error(NotFound(_)) ->
      create_snapshot_inspect(value, serialized, snapshot_path)
    Error(error) -> build_read_error_failure_inspect(snapshot_path, error)
  }
}
