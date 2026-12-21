//// The "Do" example of rule 2 of STANDARDS.md: the limit is a parameter.

import dream_test/matchers.{match_true, require_match, should}
import dream_test/unit.{describe, it}

pub fn is_less_than(limit: Int, value: Int) -> Bool {
  value < limit
}

pub fn tests() {
  describe("STANDARDS.md rule 2, Do: an explicit parameter", [
    it("checks a value with the limit parameter", fn() {
      // Act
      let result = is_less_than(5, 3)

      // Assert
      result
      |> should
      |> match_true()
      |> require_match("3 should be below the limit 5")
    }),
  ])
}
