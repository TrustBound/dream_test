import dream_test/matcher/string.{
  match_regex, match_substring, match_suffix, start_with,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionFailure, MatchFailed, StringMatchFailure}
import dream_test/unit.{describe, it}
import gleam/option.{None, Some}
import matchers/prior_failure.{prior_failure}

pub fn tests() {
  describe("dream_test/matcher/string", [
    it("start_with passes when the prefix matches", fn() {
      // Act
      let actual_value = "hello world"

      // Assert
      actual_value
      |> should
      |> start_with("hello")
      |> require_match("should start with hello")
    }),

    it("match_suffix passes when the suffix matches", fn() {
      // Act
      let actual_value = "hello world"

      // Assert
      actual_value
      |> should
      |> match_suffix("world")
      |> require_match("should end with world")
    }),

    it("match_substring passes when substring exists", fn() {
      // Act
      let actual_value = "hello world"

      // Assert
      actual_value
      |> should
      |> match_substring("lo wo")
      |> require_match("should contain substring")
    }),

    it("start_with reports a missing prefix", fn() {
      // Act
      let actual_value = "hello world"

      // Assert
      actual_value
      |> should
      |> start_with("world")
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "start_with",
          message: "",
          payload: Some(StringMatchFailure(
            actual: "hello world",
            pattern: "world",
            operation: "start_with",
          )),
        )),
      )
      |> require_match("start_with should report the failure")
    }),

    it("start_with passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> start_with("a")

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("start_with should keep the earlier failure")
    }),

    it("match_suffix reports a missing suffix", fn() {
      // Act
      let actual_value = "hello world"

      // Assert
      actual_value
      |> should
      |> match_suffix("hello")
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "end_with",
          message: "",
          payload: Some(StringMatchFailure(
            actual: "hello world",
            pattern: "hello",
            operation: "end_with",
          )),
        )),
      )
      |> require_match("end_with should report the failure")
    }),

    it("match_suffix passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_suffix("a")

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("end_with should keep the earlier failure")
    }),

    it("match_substring reports a missing substring", fn() {
      // Act
      let actual_value = "hello world"

      // Assert
      actual_value
      |> should
      |> match_substring("xyz")
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "contain_string",
          message: "",
          payload: Some(StringMatchFailure(
            actual: "hello world",
            pattern: "xyz",
            operation: "contain_string",
          )),
        )),
      )
      |> require_match("contain_string should report the failure")
    }),

    it("match_substring passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_substring("a")

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("contain_string should keep the earlier failure")
    }),

    it("match_regex passes when the pattern matches", fn() {
      // Act
      let actual_value = "order-42"

      // Assert
      actual_value
      |> should
      |> match_regex("^order-[0-9]+$")
      |> require_match("order-42 should match the pattern")
    }),

    it("match_regex reports a value that does not match", fn() {
      // Act
      let actual_value = "order-x"

      // Assert
      actual_value
      |> should
      |> match_regex("^order-[0-9]+$")
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "match_regex",
          message: "",
          payload: Some(StringMatchFailure(
            actual: "order-x",
            pattern: "^order-[0-9]+$",
            operation: "match_regex",
          )),
        )),
      )
      |> require_match("match_regex should report the failure")
    }),

    it("match_regex reports an invalid pattern", fn() {
      // Act
      let actual_value = "anything"

      // Assert
      actual_value
      |> should
      |> match_regex("(")
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "match_regex",
          message: "invalid regex pattern: \"(\" CompileError(\"missing closing parenthesis\", 1)",
          payload: None,
        )),
      )
      |> require_match("match_regex should report the invalid pattern")
    }),

    it("match_regex passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_regex("a")

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("match_regex should keep the earlier failure")
    }),
  ])
}
