//// The "Do" example of rule 6 of STANDARDS.md: pipe-first matchers.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult}
import dream_test/unit.{describe, it}

pub fn check(value: Int, expected: Int) -> Result(AssertionResult, String) {
  value
  |> should
  |> match_equal(expected)
  |> require_match("message")
}

pub fn tests() {
  describe("STANDARDS.md rule 6, Do: pipe-first", [
    it("passes for equal values", fn() {
      // Act
      let outcome = check(3, 3)

      // Assert
      case outcome {
        Ok(assertion) -> Ok(assertion)
        Error(reason) -> Error(reason)
      }
    }),
  ])
}
