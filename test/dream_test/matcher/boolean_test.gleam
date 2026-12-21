import dream_test/matcher/boolean.{match_false, match_true}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionFailure, BooleanFailure, MatchFailed}
import dream_test/unit.{describe, it}
import gleam/option.{Some}
import matchers/prior_failure.{prior_failure}

pub fn tests() {
  describe("dream_test/matcher/boolean", [
    it("match_true passes for True", fn() {
      // Act
      let actual_value = True

      // Assert
      actual_value
      |> should
      |> match_true()
      |> require_match("True should be true")
    }),

    it("match_true reports a BooleanFailure for False", fn() {
      // Act
      let actual_value = False

      // Assert
      actual_value
      |> should
      |> match_true()
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "be_true",
          message: "",
          payload: Some(BooleanFailure(actual: False, expected: True)),
        )),
      )
      |> require_match("be_true should fail for False")
    }),

    it("match_true passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_true()

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("be_true should keep the earlier failure")
    }),

    it("match_false passes for False", fn() {
      // Act
      let actual_value = False

      // Assert
      actual_value
      |> should
      |> match_false()
      |> require_match("False should be false")
    }),

    it("match_false reports a BooleanFailure for True", fn() {
      // Act
      let actual_value = True

      // Assert
      actual_value
      |> should
      |> match_false()
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "be_false",
          message: "",
          payload: Some(BooleanFailure(actual: True, expected: False)),
        )),
      )
      |> require_match("be_false should fail for True")
    }),

    it("match_false passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_false()

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("be_false should keep the earlier failure")
    }),
  ])
}
