//// Matcher API for Dream Test.
////
//// Matchers are small functions you pipe values through to produce the value a
//// Dream Test `it(...)` body returns: `Result(AssertionResult, String)`.
////
//// You’ll typically:
////
//// - Start with `should` (wrap a value for matching)
//// - Apply one or more matchers (like `match_equal`, `match_some`, `match_substring`)
//// - Finish with `require_match("...")` to produce the final test result
////
//// ## Available Matchers
////
//// | Category       | Matchers                                                    |
//// |----------------|-------------------------------------------------------------|
//// | **Equality**   | `match_equal`, `match_unequal`                                     |
//// | **Boolean**    | `match_true`, `match_false`                                       |
//// | **Option**     | `match_some`, `match_none`                                        |
//// | **Result**     | `match_ok`, `match_error`                                         |
//// | **Collections**| `contain`, `match_absence`, `match_length`, `match_empty`         |
//// | **Comparison** | `match_greater_than`, `match_less_than`, `match_at_least`, `match_at_most`, `match_between`, `match_in_range`, `match_greater_than_float`, `match_less_than_float` |
//// | **String**     | `start_with`, `match_suffix`, `match_substring`, `match_regex`   |
//// | **Snapshot**   | `match_snapshot`, `match_snapshot_inspect`                  |
////
//// ## Chaining Matchers
////
//// Some matchers “unwrap” values:
//// - `match_some()` turns `Option(a)` into `a`
//// - `match_ok()` turns `Result(a, e)` into `a`
////
//// That’s why you can chain checks after them.
////
//// ## Explicit failures
////
//// Sometimes you need to explicitly return “pass” or “fail” from a branch of a
//// `case` expression. Use `succeed()` / `build_failure("...")` for that.
////
//// ## Imports
////
//// You can import individual matchers, or import the whole module and qualify
//// with `matchers.`. The examples in these docs assume you imported the matcher
//// functions you’re using.

import dream_test/matcher/boolean
import dream_test/matcher/collection
import dream_test/matcher/comparison
import dream_test/matcher/equality
import dream_test/matcher/option
import dream_test/matcher/result
import dream_test/matcher/snapshot
import dream_test/matcher/string
import dream_test/types.{
  type AssertionResult, type MatchResult, AssertionFailed, AssertionFailure,
  AssertionOk, MatchFailed, MatchOk,
}
import gleam/option.{None} as _

// =============================================================================
// Equality Matchers
// =============================================================================

/// Assert that a value equals the expected value.
///
/// Uses Gleam's structural equality (`==`).
///
/// ## Example
///
/// ### Assert that two values are equal <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/equality/be_equal.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn sum_equals_five() -> Result(AssertionResult, String) {
///   2 + 3
///   |> should
///   |> match_equal(5)
///   |> require_match("2 + 3 should equal 5")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(a)` produced by `should` (or a previous matcher)
/// - `expected`: the value you expect the actual value to equal
///
/// ## Returns
///
/// A `MatchResult(a)`:
/// - On success, the original value is preserved for further chaining.
/// - On failure, the chain becomes failed and later matchers are skipped.
pub const match_equal = equality.match_equal

/// Assert that a value does not equal the unexpected value.
///
/// ## Example
///
/// ### Assert that two values are not equal <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/equality/not_equal.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_unequal, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn sum_does_not_equal_three() -> Result(AssertionResult, String) {
///   10 + 3
///   |> should
///   |> match_unequal(3)
///   |> require_match("10 + 3 should not equal 3")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(a)` produced by `should` (or a previous matcher)
/// - `unexpected`: the value you expect the actual value to *not* equal
///
/// ## Returns
///
/// A `MatchResult(a)`:
/// - On success, the original value is preserved for further chaining.
/// - On failure, the chain becomes failed and later matchers are skipped.
pub const match_unequal = equality.match_unequal

// =============================================================================
// Boolean Matchers
// =============================================================================

/// Assert that a value is `True`.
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
pub const match_true = boolean.match_true

/// Assert that a value is `False`.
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
pub const match_false = boolean.match_false

// =============================================================================
// Option Matchers
// =============================================================================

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
pub const match_some = option.match_some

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
pub const match_none = option.match_none

// =============================================================================
// Result Matchers
// =============================================================================

/// Assert that a `Result` is `Ok` and extract its value.
///
/// If the assertion passes, the `Ok` value is passed to subsequent matchers.
/// This enables chaining like `match_ok() |> match_equal(42)`.
///
/// ## Example
///
/// ### Unwrap Ok and check the value <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/result/be_ok.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, match_ok, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn ok_holds_hello() -> Result(AssertionResult, String) {
///   Ok("hello")
///   |> should
///   |> match_ok()
///   |> match_equal("hello")
///   |> require_match("expected Ok(\"hello\")")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(Result(a, e))` produced by `should` (or a previous matcher)
///
/// ## Returns
///
/// A `MatchResult(a)` containing the unwrapped `Ok` value on success.
pub const match_ok = result.match_ok

/// Assert that a `Result` is `Error` and extract the error value.
///
/// If the assertion passes, the error value is passed to subsequent matchers.
///
/// ## Example
///
/// ### Unwrap Error and check the error value <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/result/be_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, match_error, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn error_holds_nope() -> Result(AssertionResult, String) {
///   Error("nope")
///   |> should
///   |> match_error()
///   |> match_equal("nope")
///   |> require_match("expected Error(\"nope\")")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(Result(a, e))` produced by `should` (or a previous matcher)
///
/// ## Returns
///
/// A `MatchResult(e)` containing the unwrapped error value on success.
pub const match_error = result.match_error

// =============================================================================
// Collection Matchers
// =============================================================================

/// Assert that a list contains a specific item.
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
/// A `MatchResult(List(a))` preserving the list for further chaining.
pub const contain = collection.contain

/// Assert that a list does not contain a specific item.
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
/// A `MatchResult(List(a))` preserving the list for further chaining.
pub const match_absence = collection.match_absence

/// Assert that a list has a specific length.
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
/// A `MatchResult(List(a))` preserving the list for further chaining.
pub const match_length = collection.match_length

/// Assert that a list is empty.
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
/// A `MatchResult(List(a))` preserving the list for further chaining.
pub const match_empty = collection.match_empty

// =============================================================================
// Comparison Matchers (Int)
// =============================================================================

/// Assert that an integer is greater than a threshold.
///
/// ## Example
///
/// ### Assert that an integer is greater than another <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/comparison/be_greater_than.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_greater_than, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn ten_is_greater_than_zero() -> Result(AssertionResult, String) {
///   10
///   |> should
///   |> match_greater_than(0)
///   |> require_match("expected 10 to be greater than 0")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(Int)` produced by `should` (or a previous matcher)
/// - `threshold`: the value the actual integer must be greater than
///
/// ## Returns
///
/// A `MatchResult(Int)` preserving the integer for further chaining.
pub const match_greater_than = comparison.match_greater_than

/// Assert that an integer is less than a threshold.
///
/// ## Example
///
/// ### Assert that an integer is less than another <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/comparison/be_less_than.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_less_than, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn ten_is_less_than_one_hundred() -> Result(AssertionResult, String) {
///   10
///   |> should
///   |> match_less_than(100)
///   |> require_match("expected 10 to be less than 100")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(Int)` produced by `should` (or a previous matcher)
/// - `threshold`: the value the actual integer must be less than
///
/// ## Returns
///
/// A `MatchResult(Int)` preserving the integer for further chaining.
pub const match_less_than = comparison.match_less_than

/// Assert that an integer is at least a minimum value (>=).
///
/// ## Example
///
/// ### Assert that an integer is at least a minimum <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/comparison/be_at_least.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_at_least, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn ten_is_at_least_ten() -> Result(AssertionResult, String) {
///   10
///   |> should
///   |> match_at_least(10)
///   |> require_match("expected 10 to be at least 10")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(Int)` produced by `should` (or a previous matcher)
/// - `minimum`: the minimum allowed value (inclusive)
///
/// ## Returns
///
/// A `MatchResult(Int)` preserving the integer for further chaining.
pub const match_at_least = comparison.match_at_least

/// Assert that an integer is at most a maximum value (<=).
///
/// ## Example
///
/// ### Assert that an integer is at most a maximum <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/comparison/be_at_most.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_at_most, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn ten_is_at_most_ten() -> Result(AssertionResult, String) {
///   10
///   |> should
///   |> match_at_most(10)
///   |> require_match("expected 10 to be at most 10")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(Int)` produced by `should` (or a previous matcher)
/// - `maximum`: the maximum allowed value (inclusive)
///
/// ## Returns
///
/// A `MatchResult(Int)` preserving the integer for further chaining.
pub const match_at_most = comparison.match_at_most

/// Assert that an integer is between two values (exclusive).
///
/// The value must be strictly greater than `min` and strictly less than `max`.
///
/// ## Example
///
/// ### Assert that an integer is between two bounds <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/comparison/be_between.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_between, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn five_is_between_one_and_ten() -> Result(AssertionResult, String) {
///   5
///   |> should
///   |> match_between(1, 10)
///   |> require_match("expected 5 to be between 1 and 10")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(Int)` produced by `should` (or a previous matcher)
/// - `min`: lower bound (exclusive)
/// - `max`: upper bound (exclusive)
///
/// ## Returns
///
/// A `MatchResult(Int)` preserving the integer for further chaining.
pub const match_between = comparison.match_between

/// Assert that an integer is within a range (inclusive).
///
/// The value must be >= `min` and <= `max`.
///
/// ## Example
///
/// ### Assert that an integer is in a range <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/comparison/be_in_range.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_in_range, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn ten_is_in_range_zero_to_one_hundred() -> Result(AssertionResult, String) {
///   10
///   |> should
///   |> match_in_range(0, 100)
///   |> require_match("expected 10 to be in range 0..100")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(Int)` produced by `should` (or a previous matcher)
/// - `min`: lower bound (inclusive)
/// - `max`: upper bound (inclusive)
///
/// ## Returns
///
/// A `MatchResult(Int)` preserving the integer for further chaining.
pub const match_in_range = comparison.match_in_range

/// Assert that a float is greater than a threshold.
///
/// ## Example
///
/// ### Assert that a float is greater than another <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/comparison/be_greater_than_float.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_greater_than_float, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn half_is_greater_than_zero() -> Result(AssertionResult, String) {
///   0.5
///   |> should
///   |> match_greater_than_float(0.0)
///   |> require_match("expected 0.5 to be greater than 0.0")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(Float)` produced by `should` (or a previous matcher)
/// - `threshold`: the value the actual float must be greater than
///
/// ## Returns
///
/// A `MatchResult(Float)` preserving the float for further chaining.
pub const match_greater_than_float = comparison.match_greater_than_float

/// Assert that a float is less than a threshold.
///
/// ## Example
///
/// ### Assert that a float is less than another <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/comparison/be_less_than_float.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_less_than_float, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn half_is_less_than_one() -> Result(AssertionResult, String) {
///   0.5
///   |> should
///   |> match_less_than_float(1.0)
///   |> require_match("expected 0.5 to be less than 1.0")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(Float)` produced by `should` (or a previous matcher)
/// - `threshold`: the value the actual float must be less than
///
/// ## Returns
///
/// A `MatchResult(Float)` preserving the float for further chaining.
pub const match_less_than_float = comparison.match_less_than_float

// =============================================================================
// String Matchers
// =============================================================================

/// Assert that a string starts with a prefix.
///
/// ## Example
///
/// ### Assert that a string starts with a prefix <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/string/start_with.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{require_match, should, start_with}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn greeting_starts_with_hello() -> Result(AssertionResult, String) {
///   "hello world"
///   |> should
///   |> start_with("hello")
///   |> require_match("expected string to start with \"hello\"")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(String)` produced by `should` (or a previous matcher)
/// - `prefix`: required starting substring
///
/// ## Returns
///
/// A `MatchResult(String)` preserving the string for further chaining.
pub const start_with = string.start_with

/// Assert that a string ends with a suffix.
///
/// ## Example
///
/// ### Assert that a string ends with a suffix <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/string/end_with.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_suffix, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn file_name_ends_with_gleam() -> Result(AssertionResult, String) {
///   "hello.gleam"
///   |> should
///   |> match_suffix(".gleam")
///   |> require_match("expected .gleam suffix")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(String)` produced by `should` (or a previous matcher)
/// - `suffix`: required ending substring
///
/// ## Returns
///
/// A `MatchResult(String)` preserving the string for further chaining.
pub const match_suffix = string.match_suffix

/// Assert that a string contains a substring.
///
/// ## Example
///
/// ### Assert that a string contains a substring <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/string/contain_string.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_substring, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn greeting_contains_world() -> Result(AssertionResult, String) {
///   "hello world"
///   |> should
///   |> match_substring("world")
///   |> require_match("expected substring match")
/// }
/// ```
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(String)` produced by `should` (or a previous matcher)
/// - `substring`: required substring that must be present
///
/// ## Returns
///
/// A `MatchResult(String)` preserving the string for further chaining.
pub const match_substring = string.match_substring

/// Assert that a string matches a regular expression.
///
/// The pattern is compiled using `gleam/regexp.from_string`, and the assertion
/// passes if it matches **anywhere** in the string. Use `^...$` to require a
/// full match.
///
/// If the pattern is invalid, this matcher fails (with an error message).
///
/// ## Example
///
/// ### Assert that a string matches a regular expression <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/string/match_regex.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_regex, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn identifier_matches_pattern() -> Result(AssertionResult, String) {
///   "user-123"
///   |> should
///   |> match_regex("^user-\\d+$")
///   |> require_match("expected an id like user-123")
/// }
/// ```
pub const match_regex = string.match_regex

// =============================================================================
// Snapshot Matchers
// =============================================================================

/// Assert that a string matches the content of a snapshot file.
///
/// - If snapshot **doesn't exist**: creates it and passes
/// - If snapshot **exists and matches**: passes
/// - If snapshot **exists but doesn't match**: fails
///
/// **To update a snapshot:** delete the file and re-run the test.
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
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(String)` produced by `should` (or a previous matcher)
/// - `snapshot_path`: file path used to store/compare the snapshot
///
/// ## Returns
///
/// A `MatchResult(String)` preserving the string for further chaining.
pub const match_snapshot = snapshot.match_snapshot

/// Assert that any value matches a snapshot (using string.inspect).
///
/// Serializes the value using `string.inspect` and compares against
/// the stored snapshot. Useful for testing complex data structures.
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
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(value)` produced by `should` (or a previous matcher)
/// - `snapshot_path`: file path used to store/compare the snapshot
///
/// ## Returns
///
/// A `MatchResult(value)` preserving the unwrapped value for further chaining.
pub const match_snapshot_inspect = snapshot.match_snapshot_inspect

/// Delete a snapshot file.
///
/// Use this to force regeneration of a snapshot on the next test run.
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
/// ## Parameters
///
/// - `snapshot_path`: the file path to delete
///
/// ## Returns
///
/// `Result(Nil, String)`:
/// - `Ok(Nil)` if the snapshot was deleted (or didn't exist)
/// - `Error(file_error)` with the failed path and cause
pub const delete_snapshot = snapshot.delete_snapshot

/// Delete all snapshot files in a directory.
///
/// Deletes all files with the `.snap` extension in the given directory.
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
/// ## Parameters
///
/// - `directory`: the directory to scan (non-recursively)
///
/// ## Returns
///
/// `Result(Int, String)`:
/// - `Ok(count)` with the number of `.snap` files deleted
/// - `Error(file_error)` with the failed path and cause
pub const delete_snapshots_in_directory = snapshot.delete_snapshots_in_directory

/// Start a matcher chain.
///
/// This wraps a value so it can be piped through matchers.
/// Every matcher chain starts with `should`.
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
/// - `value`: any value you want to make assertions about
///
/// ## Returns
///
/// A `MatchResult(a)` containing `value`. Subsequent matchers will either:
/// - preserve this value (for “checking” matchers), or
/// - transform it (for “unwrapping” matchers like `match_some` / `match_ok`).
pub fn should(value value: a) -> MatchResult(a) {
  MatchOk(value)
}

// =============================================================================
// Terminal Operations
// =============================================================================

/// Complete a matcher chain and provide a failure message.
///
/// This is the **terminal operation** that ends every matcher chain. It
/// converts the `MatchResult` into an `AssertionResult` that the test runner
/// understands.
///
/// If the matcher passed, returns `AssertionOk`. If it failed, returns
/// `AssertionFailed` with the provided message.
///
/// ## Example
///
/// ### Assert that two values are equal <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/equality/be_equal.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn sum_equals_five() -> Result(AssertionResult, String) {
///   2 + 3
///   |> should
///   |> match_equal(5)
///   |> require_match("2 + 3 should equal 5")
/// }
/// ```
///
/// ## Parameters
///
/// - `result`: the `MatchResult(a)` produced by `should` and matchers
/// - `message`: message to show if the chain failed
///
/// ## Returns
///
/// The callback chooses the error type in `Result(AssertionResult, failure)`.
///
/// - `Ok(AssertionOk)` when the chain passed
/// - `Ok(AssertionFailed(...))` when the chain failed
///
/// (This function currently never returns `Error`, but the `Result` shape keeps
/// test bodies uniform for `dream_test/unit`: `fn() { ... } -> Result(AssertionResult, String)`.)
///
/// ## Writing Good Messages
///
/// Good failure messages explain **what should have happened**:
/// - ✓ "User should be authenticated after login"
/// - ✓ "Cart total should include tax"
/// - ✗ "wrong"
/// - ✗ "failed"
///
pub fn require_match(
  result result: MatchResult(a),
  message message: String,
) -> Result(AssertionResult, failure) {
  Ok(build_assertion(result, message))
}

/// Explicitly fail a test with a message.
///
/// Use this when you need to fail a test in a conditional branch where
/// the normal matcher chain doesn't apply.
///
/// ## Example
///
/// ### Fail or succeed in a case branch <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/fail_with.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{build_failure, succeed}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn one_plus_one_is_two() -> Result(AssertionResult, String) {
///   Ok(case 1 + 1 {
///     2 -> succeed()
///     _ -> build_failure("expected 1 + 1 to be 2")
///   })
/// }
/// ```
///
/// ## When to Use
///
/// - In `case` branches that represent unexpected states
/// - When testing that something does NOT happen
/// - As a placeholder for unimplemented test branches
///
/// ## Returns
///
/// An `AssertionResult` you can wrap in `Ok(...)` from a test body.
///
/// If you want to abort a test immediately (rather than “failing a matcher”),
/// return `Error("...")` from the test body instead.
///
pub fn build_failure(message message: String) -> AssertionResult {
  AssertionFailed(AssertionFailure(
    operator: "fail_with",
    message: message,
    payload: None,
  ))
}

/// Explicitly mark a matcher chain as successful.
///
/// Use this when you need to explicitly succeed in a conditional branch,
/// as the counterpart to `build_failure`.
///
/// ## Example
///
/// ### Fail or succeed in a case branch <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/fail_with.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{build_failure, succeed}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn one_plus_one_is_two() -> Result(AssertionResult, String) {
///   Ok(case 1 + 1 {
///     2 -> succeed()
///     _ -> build_failure("expected 1 + 1 to be 2")
///   })
/// }
/// ```
///
/// ## When to Use
///
/// - In `case` branches where success is the expected outcome
/// - When all branches of a case must return an `AssertionResult`
/// - To make intent explicit rather than relying on implicit success
///
/// ## Returns
///
/// `AssertionOk`.
///
pub fn succeed() -> AssertionResult {
  AssertionOk
}

fn build_assertion(result: MatchResult(a), message: String) -> AssertionResult {
  case result {
    MatchOk(_) -> AssertionOk
    MatchFailed(failure) ->
      AssertionFailed(AssertionFailure(..failure, message: message))
  }
}
