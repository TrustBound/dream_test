import dream_test/matcher/option.{match_none, match_some} as _
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionFailure, MatchFailed, MatchOk, OptionFailure}
import dream_test/unit.{describe, it}
import gleam/option.{None, Some}
import matchers/prior_failure.{prior_failure}

pub fn tests() {
  describe("dream_test/matcher/option", [
    it("match_some passes for Some", fn() {
      // Act
      let actual_value = Some(123)

      // Assert
      actual_value
      |> should
      |> match_some()
      |> require_match("Some(123) should be some")
    }),

    it("match_some unwraps the inner value", fn() {
      // Act
      let actual_value = Some(123)

      // Assert
      actual_value
      |> should
      |> match_some()
      |> should
      |> match_equal(MatchOk(123))
      |> require_match("be_some should give the inner value")
    }),

    it("match_some reports an OptionFailure for None", fn() {
      // Act
      let actual_value = None

      // Assert
      actual_value
      |> should
      |> match_some()
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "be_some",
          message: "",
          payload: Some(OptionFailure(actual: "None", expected_some: True)),
        )),
      )
      |> require_match("be_some should fail for None")
    }),

    it("match_some passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_some()

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("be_some should keep the earlier failure")
    }),

    it("match_none passes for None", fn() {
      // Act
      let actual_value = None

      // Assert
      actual_value
      |> should
      |> match_none()
      |> require_match("None should be none")
    }),

    it("match_none reports an OptionFailure for Some", fn() {
      // Act
      let actual_value = Some("x")

      // Assert
      actual_value
      |> should
      |> match_none()
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "be_none",
          message: "",
          payload: Some(OptionFailure(
            actual: "Some(\"x\")",
            expected_some: False,
          )),
        )),
      )
      |> require_match("be_none should fail for Some")
    }),

    it("match_none passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_none()

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("be_none should keep the earlier failure")
    }),
  ])
}
