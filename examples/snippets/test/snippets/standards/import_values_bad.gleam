// ❌ Bad: Redundant alias
import dream_test/matchers.{match_equal, require_match} as should
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("STANDARDS.md rule 7, Bad: a redundant alias", [
    it("works, but every matcher needs the prefix", fn() {
      // Act
      let actual_value = 1 + 1

      // Assert
      actual_value
      |> should.should
      |> match_equal(2)
      |> require_match("1 + 1 should be 2")
    }),
  ])
}
