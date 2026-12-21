import dream_test/matchers.{build_failure}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type MatchResult, AssertionOk, MatchFailed, MatchOk}
import dream_test/unit.{describe, it}

pub fn tests() -> TestSuite {
  describe("Feature name", [
    it("does something when condition", fn() {
      // Act
      let result = some_function()

      // Assert
      case result {
        MatchOk(_) -> Ok(AssertionOk)
        MatchFailed(_) -> Ok(build_failure("Expected success"))
      }
    }),
  ])
}

/// The function under test of the example. It matches, so the test
/// passes.
fn some_function() -> MatchResult(Int) {
  MatchOk(42)
}
