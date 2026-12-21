//// Option matchers for dream_test.
////
//// These matchers work with `Option(a)` values and are re-exported through
//// `dream_test/matchers`.
////
//// `match_some()` unwraps `Some(value)` so you can keep matching on the inner
//// value. `match_none()` asserts the option is empty.
////
//// ## Example
////
//// ### Unwrap Some and check the inner value <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/option/be_some.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/matchers.{match_equal, match_some, require_match, should}
//// import dream_test/types.{type AssertionResult}
//// import gleam/option.{Some}
////
//// pub fn some_holds_forty_two() -> Result(AssertionResult, String) {
////   Some(42)
////   |> should
////   |> match_some()
////   |> match_equal(42)
////   |> require_match("expected Some(42)")
//// }
//// ```

import dream_test/types.{
  type MatchResult, AssertionFailure, MatchFailed, MatchOk, OptionFailure,
}
import gleam/option.{type Option, None, Some}
import gleam/string.{inspect}

/// Assert that an `Option` is `Some` and extract its value.
///
/// If the assertion passes, the inner value is passed to subsequent matchers.
/// This enables chaining like `match_some() |> match_equal(42)`.
///
/// ## Example
///
/// ### Unwrap Some and check the inner value <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/option/be_some.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, match_some, require_match, should}
/// import dream_test/types.{type AssertionResult}
/// import gleam/option.{Some}
///
/// pub fn some_holds_forty_two() -> Result(AssertionResult, String) {
///   Some(42)
///   |> should
///   |> match_some()
///   |> match_equal(42)
///   |> require_match("expected Some(42)")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(Option(a))` produced by `should` (or a previous matcher)
///
/// ## Returns
///
/// A `MatchResult(a)`:
/// - On `Some(value)`, the chain continues with the unwrapped `value`.
/// - On `None`, the chain becomes failed and later matchers are skipped.
///
pub fn match_some(
  value_or_result value_or_result: MatchResult(Option(a)),
) -> MatchResult(a) {
  case value_or_result {
    MatchFailed(failure) -> MatchFailed(failure)
    MatchOk(actual) -> validate_is_some(actual)
  }
}

/// Assert that an `Option` is `None`.
///
/// ## Example
///
/// ### Assert that an option is None <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/option/be_none.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_none, require_match, should}
/// import dream_test/types.{type AssertionResult}
/// import gleam/option.{None}
///
/// pub fn none_is_empty() -> Result(AssertionResult, String) {
///   None
///   |> should
///   |> match_none()
///   |> require_match("expected None")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(Option(a))` produced by `should` (or a previous matcher)
///
/// ## Returns
///
/// A `MatchResult(Nil)` that continues the chain with `Nil` on success.
///
pub fn match_none(
  value_or_result value_or_result: MatchResult(Option(a)),
) -> MatchResult(Nil) {
  case value_or_result {
    MatchFailed(failure) -> MatchFailed(failure)
    MatchOk(actual) -> validate_is_none(actual)
  }
}

fn validate_is_some(actual: Option(a)) -> MatchResult(a) {
  case actual {
    Some(value) -> MatchOk(value)
    None -> {
      let payload = OptionFailure(actual: "None", expected_some: True)

      MatchFailed(AssertionFailure(
        operator: "be_some",
        message: "",
        payload: Some(payload),
      ))
    }
  }
}

fn validate_is_none(actual: Option(a)) -> MatchResult(Nil) {
  case actual {
    None -> MatchOk(Nil)
    Some(value) -> {
      let payload =
        OptionFailure(
          actual: "Some(" <> inspect(value) <> ")",
          expected_some: False,
        )

      MatchFailed(AssertionFailure(
        operator: "be_none",
        message: "",
        payload: Some(payload),
      ))
    }
  }
}
