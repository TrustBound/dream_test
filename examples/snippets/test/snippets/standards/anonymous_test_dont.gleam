//// The "Don't" example of rule 3 of STANDARDS.md: an anonymous test body.
//// Test files may use it; library code under `src/` must not. The test
//// run runs this suite.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}

pub fn math_tests() -> TestSuite {
  describe("math", [
    it("adds numbers", fn() {
      // Act
      let actual_value = 1 + 2

      // Assert
      actual_value
      |> should
      |> match_equal(3)
      |> require_match("1 + 2 should be 3")
    }),
  ])
}

pub fn tests() -> TestSuite {
  math_tests()
}
