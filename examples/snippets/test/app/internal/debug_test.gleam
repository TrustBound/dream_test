import app/internal/debug.{prefix}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("internal/debug", [
    it("returns the reference prefix", fn() {
      // Act
      let actual = prefix()
      // Assert
      actual
      |> should
      |> match_equal("debug: ")
      |> require_match("returns the reference prefix")
    }),
  ])
}
