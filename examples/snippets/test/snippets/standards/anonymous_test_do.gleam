//// The "Do" example of rule 3 of STANDARDS.md: the test body is a named
//// function. The test run runs this suite.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type AssertionResult}
import dream_test/unit.{describe, it}

pub fn math_tests() -> TestSuite {
  describe("math", [
    it("adds numbers", adds_numbers_test),
  ])
}

pub fn tests() -> TestSuite {
  math_tests()
}

fn adds_numbers_test() -> Result(AssertionResult, String) {
  // Act
  let actual_value = 1 + 2

  // Assert
  actual_value
  |> should
  |> match_equal(3)
  |> require_match("1 + 2 should be 3")
}
