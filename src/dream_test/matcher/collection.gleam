//// Collection matchers for dream_test.
////
//// These matchers work with `List(a)` values and are re-exported through
//// `dream_test/matchers`.
////
//// Use them to assert collection properties like length, emptiness, and
//// membership.
////
//// ## Example
////
//// ### Assert the length of a list <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/collection/have_length.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/matchers.{match_length, require_match, should}
//// import dream_test/types.{type AssertionResult}
////
//// pub fn list_has_three_items() -> Result(AssertionResult, String) {
////   [1, 2, 3]
////   |> should
////   |> match_length(3)
////   |> require_match("expected list length 3")
//// }
//// ```

import dream_test/types.{
  type MatchResult, AssertionFailure, CollectionFailure, MatchFailed, MatchOk,
}
import gleam/int.{to_string}
import gleam/list.{contains, length}
import gleam/option.{Some}
import gleam/string.{inspect}

/// Assert that a list contains a specific item.
///
/// Use this when you want to assert membership while preserving the original
/// list for further checks.
///
/// ## Example
///
/// ### Assert that a list contains an item <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/collection/contain.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{contain, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn list_contains_two() -> Result(AssertionResult, String) {
///   [1, 2, 3]
///   |> should
///   |> contain(2)
///   |> require_match("expected list to contain 2")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(List(a))` produced by `should` (or a previous matcher)
/// - `expected_item`: the item that must be present in the list
///
/// ## Returns
///
/// A `MatchResult(List(a))`:
/// - On success, preserves the list for further chaining.
/// - On failure, the chain becomes failed and later matchers are skipped.
///
pub fn contain(
  value_or_result value_or_result: MatchResult(List(a)),
  expected_item expected_item: a,
) -> MatchResult(List(a)) {
  case value_or_result {
    MatchFailed(failure) -> MatchFailed(failure)
    MatchOk(actual_list) -> validate_contains(actual_list, expected_item)
  }
}

/// Assert that a list does not contain a specific item.
///
/// Use this when you want to assert absence while preserving the original list
/// for further checks.
///
/// ## Example
///
/// ### Assert that a list does not contain an item <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/collection/not_contain.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_absence, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn list_does_not_contain_d() -> Result(AssertionResult, String) {
///   ["a", "b", "c"]
///   |> should
///   |> match_absence("d")
///   |> require_match("expected list to not contain \"d\"")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(List(a))` produced by `should` (or a previous matcher)
/// - `unexpected_item`: the item that must *not* be present in the list
///
/// ## Returns
///
/// A `MatchResult(List(a))`:
/// - On success, preserves the list for further chaining.
/// - On failure, the chain becomes failed and later matchers are skipped.
///
pub fn match_absence(
  value_or_result value_or_result: MatchResult(List(a)),
  unexpected_item unexpected_item: a,
) -> MatchResult(List(a)) {
  case value_or_result {
    MatchFailed(failure) -> MatchFailed(failure)
    MatchOk(actual_list) -> validate_not_contains(actual_list, unexpected_item)
  }
}

/// Assert that a list has a specific length.
///
/// Use this when you need to assert exact list length while preserving the list
/// for further checks.
///
/// ## Example
///
/// ### Assert the length of a list <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/collection/have_length.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_length, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn list_has_three_items() -> Result(AssertionResult, String) {
///   [1, 2, 3]
///   |> should
///   |> match_length(3)
///   |> require_match("expected list length 3")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(List(a))` produced by `should` (or a previous matcher)
/// - `expected_length`: the exact length the list must have
///
/// ## Returns
///
/// A `MatchResult(List(a))`:
/// - On success, preserves the list for further chaining.
/// - On failure, the chain becomes failed and later matchers are skipped.
///
pub fn match_length(
  value_or_result value_or_result: MatchResult(List(a)),
  expected_length expected_length: Int,
) -> MatchResult(List(a)) {
  case value_or_result {
    MatchFailed(failure) -> MatchFailed(failure)
    MatchOk(actual_list) -> validate_length(actual_list, expected_length)
  }
}

/// Assert that a list is empty.
///
/// Use this when you want to assert there are no values while preserving the
/// list for further checks.
///
/// ## Example
///
/// ### Assert that a list is empty <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/collection/be_empty.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_empty, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn list_is_empty() -> Result(AssertionResult, String) {
///   []
///   |> should
///   |> match_empty()
///   |> require_match("expected empty list")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(List(a))` produced by `should` (or a previous matcher)
///
/// ## Returns
///
/// A `MatchResult(List(a))`:
/// - On success, preserves the list for further chaining.
/// - On failure, the chain becomes failed and later matchers are skipped.
///
pub fn match_empty(
  value_or_result value_or_result: MatchResult(List(a)),
) -> MatchResult(List(a)) {
  case value_or_result {
    MatchFailed(failure) -> MatchFailed(failure)
    MatchOk(actual_list) -> validate_is_empty(actual_list)
  }
}

fn validate_contains(
  actual_list: List(a),
  expected_item: a,
) -> MatchResult(List(a)) {
  case contains(actual_list, expected_item) {
    True -> MatchOk(actual_list)
    False -> {
      let payload =
        CollectionFailure(
          actual: inspect(actual_list),
          expected: inspect(expected_item),
          operation: "contain",
        )

      MatchFailed(AssertionFailure(
        operator: "contain",
        message: "",
        payload: Some(payload),
      ))
    }
  }
}

fn validate_not_contains(
  actual_list: List(a),
  unexpected_item: a,
) -> MatchResult(List(a)) {
  case contains(actual_list, unexpected_item) {
    False -> MatchOk(actual_list)
    True -> {
      let payload =
        CollectionFailure(
          actual: inspect(actual_list),
          expected: "not " <> inspect(unexpected_item),
          operation: "not_contain",
        )

      MatchFailed(AssertionFailure(
        operator: "not_contain",
        message: "",
        payload: Some(payload),
      ))
    }
  }
}

fn validate_length(
  actual_list: List(a),
  expected_length: Int,
) -> MatchResult(List(a)) {
  let actual_length = length(actual_list)

  case actual_length == expected_length {
    True -> MatchOk(actual_list)
    False -> {
      let payload =
        CollectionFailure(
          actual: "list with length " <> to_string(actual_length),
          expected: "list with length " <> to_string(expected_length),
          operation: "have_length",
        )

      MatchFailed(AssertionFailure(
        operator: "have_length",
        message: "",
        payload: Some(payload),
      ))
    }
  }
}

fn validate_is_empty(actual_list: List(a)) -> MatchResult(List(a)) {
  case actual_list {
    [] -> MatchOk(actual_list)
    _ -> {
      let payload =
        CollectionFailure(
          actual: inspect(actual_list),
          expected: "[]",
          operation: "be_empty",
        )

      MatchFailed(AssertionFailure(
        operator: "be_empty",
        message: "",
        payload: Some(payload),
      ))
    }
  }
}
