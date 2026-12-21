import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/types.{
  type AssertionResult, type Status, AssertionFailed, AssertionOk,
  AssertionPending, AssertionSkipped, Failed, Passed, Pending, Skipped,
}
import dream_test/unit.{describe, it}

pub fn status_of(result: AssertionResult) -> Status {
  case result {
    AssertionOk -> Passed
    AssertionFailed(_) -> Failed
    AssertionSkipped -> Skipped
    AssertionPending -> Pending
  }
}

pub fn tests() -> TestSuite {
  describe("AssertionPending", [
    it("is the result of a pending test", fn() {
      // Act
      let actual_value = status_of(AssertionPending)

      // Assert
      actual_value
      |> should
      |> match_equal(Pending)
      |> require_match("expected the status Pending")
    }),
  ])
}
