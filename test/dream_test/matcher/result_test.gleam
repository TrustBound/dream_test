import dream_test/matcher/result.{match_error, match_ok}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionFailure, MatchFailed, MatchOk, ResultFailure}
import dream_test/unit.{describe, it}
import gleam/option.{Some}
import matchers/prior_failure.{prior_failure}

pub fn tests() {
  describe("dream_test/matcher/result", [
    it("match_ok passes for Ok", fn() {
      // Act
      let actual_value = Ok(1)

      // Assert
      actual_value
      |> should
      |> match_ok()
      |> require_match("Ok(1) should be ok")
    }),

    it("match_ok unwraps the Ok value", fn() {
      // Act
      let actual_value = Ok(1)

      // Assert
      actual_value
      |> should
      |> match_ok()
      |> should
      |> match_equal(MatchOk(1))
      |> require_match("be_ok should give the Ok value")
    }),

    it("match_ok reports a ResultFailure for Error", fn() {
      // Act
      let actual_value = Error("nope")

      // Assert
      actual_value
      |> should
      |> match_ok()
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "be_ok",
          message: "",
          payload: Some(ResultFailure(
            actual: "Error(\"nope\")",
            expected_ok: True,
          )),
        )),
      )
      |> require_match("be_ok should fail for Error")
    }),

    it("match_ok passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_ok()

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("be_ok should keep the earlier failure")
    }),

    it("match_error passes for Error", fn() {
      // Act
      let actual_value = Error("nope")

      // Assert
      actual_value
      |> should
      |> match_error()
      |> require_match("Error(\"nope\") should be error")
    }),

    it("match_error reports a ResultFailure for Ok", fn() {
      // Act
      let actual_value = Ok(42)

      // Assert
      actual_value
      |> should
      |> match_error()
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "be_error",
          message: "",
          payload: Some(ResultFailure(actual: "Ok(42)", expected_ok: False)),
        )),
      )
      |> require_match("be_error should fail for Ok")
    }),

    it("match_error passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_error()

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("be_error should keep the earlier failure")
    }),
  ])
}
