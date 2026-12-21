import dream_test/matcher/equality.{match_equal, match_unequal}
import dream_test/matchers.{require_match, should}
import dream_test/types.{AssertionFailure, EqualityFailure, MatchFailed}
import dream_test/unit.{describe, it}
import gleam/option.{Some}
import matchers/prior_failure.{prior_failure}

pub fn tests() {
  describe("dream_test/matcher/equality", [
    it("equal passes for equal values", fn() {
      // Act
      let actual_value = 1

      // Assert
      actual_value
      |> should
      |> match_equal(1)
      |> require_match("1 should equal 1")
    }),

    it("match_equal reports both values when they differ", fn() {
      // Act
      let actual_value = "actual"

      // Assert
      actual_value
      |> should
      |> match_equal("expected")
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "be_equal",
          message: "",
          payload: Some(EqualityFailure(
            actual: "\"actual\"",
            expected: "\"expected\"",
          )),
        )),
      )
      |> require_match("be_equal should fail with both inspected values")
    }),

    it("match_equal passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_equal(1)

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("be_equal should keep the earlier failure")
    }),

    it("match_unequal passes for different values", fn() {
      // Act
      let actual_value = 1

      // Assert
      actual_value
      |> should
      |> match_unequal(2)
      |> require_match("1 should not equal 2")
    }),

    it("match_unequal reports the value when both are equal", fn() {
      // Act
      let actual_value = [1, 2]

      // Assert
      actual_value
      |> should
      |> match_unequal([1, 2])
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "not_equal",
          message: "",
          payload: Some(EqualityFailure(
            actual: "[1, 2]",
            expected: "not [1, 2]",
          )),
        )),
      )
      |> require_match("not_equal should fail for equal values")
    }),

    it("match_unequal passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_unequal(1)

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("not_equal should keep the earlier failure")
    }),
  ])
}
