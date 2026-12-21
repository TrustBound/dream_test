// ✅ Good: Unqualified for pipe-friendly DSL
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("STANDARDS.md rule 7, Good: unqualified DSL imports", [
    it("reads well in a pipe", fn() {
      // Act
      let actual_value = 1 + 1

      // Assert
      actual_value
      |> should
      |> match_equal(2)
      |> require_match("1 + 1 should be 2")
    }),
  ])
}
