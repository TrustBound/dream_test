//// Boolean matchers for dream_test.
////
//// These matchers check boolean values and are re-exported through
//// `dream_test/matchers`.
////
//// Use them in a matcher chain when you want to assert a boolean condition.
////
//// ## Example
////
//// ### Assert that a value is true <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/boolean/be_true.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/matchers.{match_true, require_match, should}
//// import dream_test/types.{type AssertionResult}
////
//// pub fn true_is_true() -> Result(AssertionResult, String) {
////   True
////   |> should
////   |> match_true()
////   |> require_match("expected True")
//// }
//// ```

import dream_test/types.{
  type MatchResult, AssertionFailure, BooleanFailure, MatchFailed, MatchOk,
}
import gleam/option.{Some}

/// Assert that a value is `True`.
///
/// Use this when your value is expected to be `True` and you want a useful
/// failure payload when it isn't.
///
/// ## Example
///
/// ### Assert that a value is true <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/boolean/be_true.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_true, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn true_is_true() -> Result(AssertionResult, String) {
///   True
///   |> should
///   |> match_true()
///   |> require_match("expected True")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(Bool)` produced by `should` (or a previous matcher)
///
/// ## Returns
///
/// A `MatchResult(Bool)` preserving the boolean for further chaining.
///
pub fn match_true(
  value_or_result value_or_result: MatchResult(Bool),
) -> MatchResult(Bool) {
  case value_or_result {
    MatchFailed(failure) -> MatchFailed(failure)
    MatchOk(actual) -> validate_is_true(actual)
  }
}

/// Assert that a value is `False`.
///
/// Use this when your value is expected to be `False` and you want a useful
/// failure payload when it isn't.
///
/// ## Example
///
/// ### Assert that a value is false <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/boolean/be_false.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_false, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn false_is_false() -> Result(AssertionResult, String) {
///   False
///   |> should
///   |> match_false()
///   |> require_match("expected False")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(Bool)` produced by `should` (or a previous matcher)
///
/// ## Returns
///
/// A `MatchResult(Bool)` preserving the boolean for further chaining.
///
pub fn match_false(
  value_or_result value_or_result: MatchResult(Bool),
) -> MatchResult(Bool) {
  case value_or_result {
    MatchFailed(failure) -> MatchFailed(failure)
    MatchOk(actual) -> validate_is_false(actual)
  }
}

fn validate_is_true(actual: Bool) -> MatchResult(Bool) {
  case actual {
    True -> MatchOk(True)
    False -> {
      let payload = BooleanFailure(actual: False, expected: True)

      MatchFailed(AssertionFailure(
        operator: "be_true",
        message: "",
        payload: Some(payload),
      ))
    }
  }
}

fn validate_is_false(actual: Bool) -> MatchResult(Bool) {
  case actual {
    False -> MatchOk(False)
    True -> {
      let payload = BooleanFailure(actual: True, expected: False)

      MatchFailed(AssertionFailure(
        operator: "be_false",
        message: "",
        payload: Some(payload),
      ))
    }
  }
}
