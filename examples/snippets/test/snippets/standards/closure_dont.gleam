//// The "Don't" example of rule 2 of STANDARDS.md: a closure that captures
//// `limit`. It compiles and works, but it hides the dependency.

import dream_test/matchers.{match_true, require_match, should}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("STANDARDS.md rule 2, Don't: a closure", [
    it("checks a value with the captured limit", fn() {
      // Arrange
      let is_below_five = make_checker(5)

      // Act
      let result = is_below_five(3)

      // Assert
      result
      |> should
      |> match_true()
      |> require_match("3 should be below the captured limit 5")
    }),
  ])
}

fn make_checker(limit) {
  fn(value) { value < limit }
}
