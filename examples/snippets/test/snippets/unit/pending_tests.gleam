import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it, pending}

pub fn tests() {
  describe("Cart", [
    it("starts empty", fn() {
      // Act
      let actual_value = []

      // Assert
      actual_value
      |> should
      |> match_equal([])
      |> require_match("a new cart should be empty")
    }),
    pending("adds an item"),
    pending("removes an item"),
  ])
}
