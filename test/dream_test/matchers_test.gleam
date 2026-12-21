import dream_test/matchers.{
  build_failure, match_equal, require_match, should, succeed,
}
import dream_test/types.{
  AssertionFailed, AssertionFailure, AssertionOk, EqualityFailure, MatchOk,
}
import dream_test/unit.{describe, it}
import gleam/option.{None, Some}

pub fn tests() {
  describe("dream_test/matchers", [
    it("should wraps values in a MatchOk", fn() {
      // Act
      let actual_value = should(123)

      // Assert
      case actual_value {
        MatchOk(123) -> Ok(AssertionOk)
        _ ->
          Ok(
            AssertionFailed(AssertionFailure(
              operator: "should",
              message: "expected MatchOk(123)",
              payload: None,
            )),
          )
      }
    }),

    it("require_match turns MatchOk into Ok(AssertionOk)", fn() {
      // Act
      let observed_value = 1
      // Assert
      observed_value
      |> should
      |> match_equal(1)
      |> require_match("should be 1")
    }),

    it("require_match puts its message on a failure", fn() {
      // Act
      let actual_value =
        should(1)
        |> match_equal(2)
        |> require_match("one is not two")

      // Assert
      actual_value
      |> should
      |> match_equal(
        Ok(
          AssertionFailed(AssertionFailure(
            operator: "be_equal",
            message: "one is not two",
            payload: Some(EqualityFailure(actual: "1", expected: "2")),
          )),
        ),
      )
      |> require_match(
        "or_fail_with should keep the failure and set the message",
      )
    }),

    it("build_failure produces AssertionFailed with the message", fn() {
      // Act
      let actual_value = build_failure("nope")

      // Assert
      actual_value
      |> should
      |> match_equal(
        AssertionFailed(AssertionFailure(
          operator: "fail_with",
          message: "nope",
          payload: None,
        )),
      )
      |> require_match("fail_with should create the expected failure")
    }),

    it("succeed produces AssertionOk", fn() {
      // Act
      let actual_value = succeed()

      // Assert
      actual_value
      |> should
      |> match_equal(AssertionOk)
      |> require_match("succeed should return AssertionOk")
    }),
  ])
}
