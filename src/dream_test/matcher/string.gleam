//// String matchers for dream_test.
////
//// These matchers work with `String` values and are re-exported through
//// `dream_test/matchers`.
////
//// Use them to assert string structure (prefix/suffix/substring) while
//// preserving the original string for further chaining.
////
//// ## Example
////
//// ### Assert that a string starts with a prefix <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/matchers/string/start_with.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/matchers.{require_match, should, start_with}
//// import dream_test/types.{type AssertionResult}
////
//// pub fn greeting_starts_with_hello() -> Result(AssertionResult, String) {
////   "hello world"
////   |> should
////   |> start_with("hello")
////   |> require_match("expected string to start with \"hello\"")
//// }
//// ```

import dream_test/types.{
  type MatchResult, AssertionFailure, MatchFailed, MatchOk, StringMatchFailure,
}
import gleam/option.{None, Some}
import gleam/regexp.{type CompileError, type Regexp, check, from_string}
import gleam/string.{contains, ends_with, inspect, starts_with}

/// Assert that a string starts with a prefix.
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(String)` produced by `should` (or a previous matcher)
/// - `prefix`: required starting substring
///
/// ## Returns
///
/// A `MatchResult(String)` preserving the string for further chaining.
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
pub fn start_with(
  value_or_result value_or_result: MatchResult(String),
  prefix prefix: String,
) -> MatchResult(String) {
  case value_or_result {
    MatchFailed(failure) -> MatchFailed(failure)
    MatchOk(actual) -> validate_starts_with(actual, prefix)
  }
}

/// Assert that a string ends with a suffix.
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(String)` produced by `should` (or a previous matcher)
/// - `suffix`: required ending substring
///
/// ## Returns
///
/// A `MatchResult(String)` preserving the string for further chaining.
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
pub fn match_suffix(
  value_or_result value_or_result: MatchResult(String),
  suffix suffix: String,
) -> MatchResult(String) {
  case value_or_result {
    MatchFailed(failure) -> MatchFailed(failure)
    MatchOk(actual) -> validate_ends_with(actual, suffix)
  }
}

/// Assert that a string contains a substring.
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(String)` produced by `should` (or a previous matcher)
/// - `substring`: required substring that must be present
///
/// ## Returns
///
/// A `MatchResult(String)` preserving the string for further chaining.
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
pub fn match_substring(
  value_or_result value_or_result: MatchResult(String),
  substring substring: String,
) -> MatchResult(String) {
  case value_or_result {
    MatchFailed(failure) -> MatchFailed(failure)
    MatchOk(actual) -> validate_contains_string(actual, substring)
  }
}

/// Assert that a string matches a regular expression.
///
/// The regex pattern is compiled using `gleam/regexp.from_string`.
///
/// The assertion passes if the pattern matches **anywhere** within the string
/// (it is not implicitly anchored). Use `^...$` if you want to require a full
/// string match.
///
/// If the pattern is invalid, the matcher fails (with an error message, and no
/// structured payload).
///
/// ## Parameters
///
/// - `value_or_result`: the `MatchResult(String)` produced by `should` (or a previous matcher)
/// - `pattern`: the regular expression pattern string
///
/// ## Returns
///
/// A `MatchResult(String)` preserving the string for further chaining.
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
pub fn match_regex(
  value_or_result value_or_result: MatchResult(String),
  pattern pattern: String,
) -> MatchResult(String) {
  case value_or_result {
    MatchFailed(failure) -> MatchFailed(failure)
    MatchOk(actual) -> validate_matches_regex(actual, pattern)
  }
}

fn validate_starts_with(actual: String, prefix: String) -> MatchResult(String) {
  case starts_with(actual, prefix) {
    True -> MatchOk(actual)
    False -> {
      let payload =
        StringMatchFailure(
          actual: actual,
          pattern: prefix,
          operation: "start_with",
        )

      MatchFailed(AssertionFailure(
        operator: "start_with",
        message: "",
        payload: Some(payload),
      ))
    }
  }
}

fn validate_ends_with(actual: String, suffix: String) -> MatchResult(String) {
  case ends_with(actual, suffix) {
    True -> MatchOk(actual)
    False -> {
      let payload =
        StringMatchFailure(
          actual: actual,
          pattern: suffix,
          operation: "end_with",
        )

      MatchFailed(AssertionFailure(
        operator: "end_with",
        message: "",
        payload: Some(payload),
      ))
    }
  }
}

fn validate_contains_string(
  actual: String,
  substring: String,
) -> MatchResult(String) {
  case contains(actual, substring) {
    True -> MatchOk(actual)
    False -> {
      let payload =
        StringMatchFailure(
          actual: actual,
          pattern: substring,
          operation: "contain_string",
        )

      MatchFailed(AssertionFailure(
        operator: "contain_string",
        message: "",
        payload: Some(payload),
      ))
    }
  }
}

fn validate_matches_regex(
  actual: String,
  pattern: String,
) -> MatchResult(String) {
  case from_string(pattern) {
    Ok(compiled_regexp) ->
      validate_matches_compiled_regex(actual, pattern, compiled_regexp)
    Error(compile_error) ->
      build_invalid_regex_pattern_failure(pattern, compile_error)
  }
}

fn validate_matches_compiled_regex(
  actual: String,
  pattern: String,
  compiled_regexp: Regexp,
) -> MatchResult(String) {
  case check(compiled_regexp, actual) {
    True -> MatchOk(actual)
    False -> build_regex_no_match_failure(actual, pattern)
  }
}

fn build_regex_no_match_failure(
  actual: String,
  pattern: String,
) -> MatchResult(String) {
  let payload =
    StringMatchFailure(
      actual: actual,
      pattern: pattern,
      operation: "match_regex",
    )

  MatchFailed(AssertionFailure(
    operator: "match_regex",
    message: "",
    payload: Some(payload),
  ))
}

fn build_invalid_regex_pattern_failure(
  pattern: String,
  compile_error: CompileError,
) -> MatchResult(String) {
  MatchFailed(AssertionFailure(
    operator: "match_regex",
    message: "invalid regex pattern: "
      <> inspect(pattern)
      <> " "
      <> inspect(compile_error),
    payload: None,
  ))
}
