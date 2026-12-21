//// A function with the function-level docs that CONTRIBUTING.md asks for.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type MatchResult}

import dream_test/unit.{describe, it}

/// Checks if the value equals the expected value.
///
/// Returns `MatchOk` if equal, `MatchFailed` with a diff otherwise.
/// Works with any type that supports equality comparison.
///
/// ## Example
///
/// ```gleam
/// 42
/// |> should
/// |> be_equal(42)
/// |> require_match("Should be 42")
/// ```
pub fn be_equal(
  value_or_result value_or_result: MatchResult(a),
  expected expected: a,
) -> MatchResult(a) {
  match_equal(value_or_result, expected)
}

pub fn tests() {
  describe("CONTRIBUTING.md: a function with function docs", [
    it("runs the example of its docs", fn() {
      // Act
      let actual_value = 42

      // Assert
      actual_value
      |> should
      |> be_equal(42)
      |> require_match("Should be 42")
    }),
  ])
}
