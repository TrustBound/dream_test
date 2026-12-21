import dream_test/matchers.{be_equal, fail_with, or_fail_with, should, succeed}
import dream_test/types.{
  AssertionFailed, AssertionFailure, AssertionOk, EqualityFailure, MatchOk,
}
import dream_test/unit.{describe, it}
import gleam/option.{None, Some}

pub fn tests() {
  describe("dream_test/matchers", [
    it("should wraps values in a MatchOk", fn() {
      case should(123) {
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

    it("or_fail_with turns MatchOk into Ok(AssertionOk)", fn() {
      should(1)
      |> be_equal(1)
      |> or_fail_with("should be 1")
    }),

    it("or_fail_with puts its message on a failure", fn() {
      should(1)
      |> be_equal(2)
      |> or_fail_with("one is not two")
      |> should
      |> be_equal(
        Ok(
          AssertionFailed(AssertionFailure(
            operator: "be_equal",
            message: "one is not two",
            payload: Some(EqualityFailure(actual: "1", expected: "2")),
          )),
        ),
      )
      |> or_fail_with(
        "or_fail_with should keep the failure and set the message",
      )
    }),

    it("fail_with produces AssertionFailed with the message", fn() {
      fail_with("nope")
      |> should
      |> be_equal(
        AssertionFailed(AssertionFailure(
          operator: "fail_with",
          message: "nope",
          payload: None,
        )),
      )
      |> or_fail_with("fail_with should create the expected failure")
    }),

    it("succeed produces AssertionOk", fn() {
      succeed()
      |> should
      |> be_equal(AssertionOk)
      |> or_fail_with("succeed should return AssertionOk")
    }),
  ])
}
