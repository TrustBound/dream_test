import dream_test/matcher/comparison.{
  match_at_least, match_at_most, match_between, match_greater_than,
  match_greater_than_float, match_in_range, match_less_than,
  match_less_than_float,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionFailure, ComparisonFailure, MatchFailed}
import dream_test/unit.{describe, it}
import gleam/option.{Some}
import matchers/prior_failure.{prior_failure}

pub fn tests() {
  describe("dream_test/matcher/comparison", [
    it("match_greater_than passes for greater values", fn() {
      // Act
      let actual_value = 5

      // Assert
      actual_value
      |> should
      |> match_greater_than(3)
      |> require_match("5 should be > 3")
    }),

    it("match_less_than passes for lesser values", fn() {
      // Act
      let actual_value = 5

      // Assert
      actual_value
      |> should
      |> match_less_than(10)
      |> require_match("5 should be < 10")
    }),

    it("match_at_least passes for equal values", fn() {
      // Act
      let actual_value = 5

      // Assert
      actual_value
      |> should
      |> match_at_least(5)
      |> require_match("5 should be >= 5")
    }),

    it("match_at_most passes for equal values", fn() {
      // Act
      let actual_value = 5

      // Assert
      actual_value
      |> should
      |> match_at_most(5)
      |> require_match("5 should be <= 5")
    }),

    it("match_between passes for values inside inclusive bounds", fn() {
      // Act
      let actual_value = 5

      // Assert
      actual_value
      |> should
      |> match_between(1, 10)
      |> require_match("5 should be between 1 and 10")
    }),

    it("match_in_range passes for values inside range", fn() {
      // Act
      let actual_value = 5

      // Assert
      actual_value
      |> should
      |> match_in_range(5, 6)
      |> require_match("5 should be in range [5,6]")
    }),

    it("match_greater_than_float passes for greater float values", fn() {
      // Act
      let actual_value = 1.5

      // Assert
      actual_value
      |> should
      |> match_greater_than_float(1.0)
      |> require_match("1.5 should be > 1.0")
    }),

    it("match_less_than_float passes for lesser float values", fn() {
      // Act
      let actual_value = 1.5

      // Assert
      actual_value
      |> should
      |> match_less_than_float(2.0)
      |> require_match("1.5 should be < 2.0")
    }),

    it("match_greater_than reports a value that is not greater", fn() {
      // Act
      let actual_value = 5

      // Assert
      actual_value
      |> should
      |> match_greater_than(5)
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "be_greater_than",
          message: "",
          payload: Some(ComparisonFailure(
            actual: "5",
            expected: "> 5",
            operator: "be_greater_than",
          )),
        )),
      )
      |> require_match("be_greater_than should report the failure")
    }),

    it("match_greater_than passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_greater_than(5)

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("be_greater_than should keep the earlier failure")
    }),

    it("match_less_than reports a value that is not less", fn() {
      // Act
      let actual_value = 5

      // Assert
      actual_value
      |> should
      |> match_less_than(5)
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "be_less_than",
          message: "",
          payload: Some(ComparisonFailure(
            actual: "5",
            expected: "< 5",
            operator: "be_less_than",
          )),
        )),
      )
      |> require_match("be_less_than should report the failure")
    }),

    it("match_less_than passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_less_than(5)

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("be_less_than should keep the earlier failure")
    }),

    it("match_at_least reports a value below the minimum", fn() {
      // Act
      let actual_value = 4

      // Assert
      actual_value
      |> should
      |> match_at_least(5)
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "be_at_least",
          message: "",
          payload: Some(ComparisonFailure(
            actual: "4",
            expected: ">= 5",
            operator: "be_at_least",
          )),
        )),
      )
      |> require_match("be_at_least should report the failure")
    }),

    it("match_at_least passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_at_least(5)

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("be_at_least should keep the earlier failure")
    }),

    it("match_at_most reports a value above the maximum", fn() {
      // Act
      let actual_value = 6

      // Assert
      actual_value
      |> should
      |> match_at_most(5)
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "be_at_most",
          message: "",
          payload: Some(ComparisonFailure(
            actual: "6",
            expected: "<= 5",
            operator: "be_at_most",
          )),
        )),
      )
      |> require_match("be_at_most should report the failure")
    }),

    it("match_at_most passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_at_most(5)

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("be_at_most should keep the earlier failure")
    }),

    it("match_between reports a value on the lower bound", fn() {
      // Act
      let actual_value = 1

      // Assert
      actual_value
      |> should
      |> match_between(1, 10)
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "be_between",
          message: "",
          payload: Some(ComparisonFailure(
            actual: "1",
            expected: "1 < value < 10",
            operator: "be_between",
          )),
        )),
      )
      |> require_match("be_between should report the failure")
    }),

    it("match_between passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_between(1, 10)

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("be_between should keep the earlier failure")
    }),

    it("match_in_range reports a value above the range", fn() {
      // Act
      let actual_value = 11

      // Assert
      actual_value
      |> should
      |> match_in_range(1, 10)
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "be_in_range",
          message: "",
          payload: Some(ComparisonFailure(
            actual: "11",
            expected: "1 <= value <= 10",
            operator: "be_in_range",
          )),
        )),
      )
      |> require_match("be_in_range should report the failure")
    }),

    it("match_in_range passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_in_range(1, 10)

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("be_in_range should keep the earlier failure")
    }),

    it("match_greater_than_float reports a value that is not greater", fn() {
      // Act
      let actual_value = 1.5

      // Assert
      actual_value
      |> should
      |> match_greater_than_float(1.5)
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "be_greater_than_float",
          message: "",
          payload: Some(ComparisonFailure(
            actual: "1.5",
            expected: "> 1.5",
            operator: "be_greater_than_float",
          )),
        )),
      )
      |> require_match("be_greater_than_float should report the failure")
    }),

    it("match_greater_than_float passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_greater_than_float(1.5)

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("be_greater_than_float should keep the earlier failure")
    }),

    it("match_less_than_float reports a value that is not less", fn() {
      // Act
      let actual_value = 1.5

      // Assert
      actual_value
      |> should
      |> match_less_than_float(1.5)
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "be_less_than_float",
          message: "",
          payload: Some(ComparisonFailure(
            actual: "1.5",
            expected: "< 1.5",
            operator: "be_less_than_float",
          )),
        )),
      )
      |> require_match("be_less_than_float should report the failure")
    }),

    it("match_less_than_float passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_less_than_float(1.5)

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("be_less_than_float should keep the earlier failure")
    }),
  ])
}
