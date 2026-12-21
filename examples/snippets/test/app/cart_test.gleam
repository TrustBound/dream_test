import app/cart.{total}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("cart", [
    it("returns the reference total", fn() {
      // Act
      let actual = total([12, 7, 3])
      // Assert
      actual
      |> should
      |> match_equal(22)
      |> require_match("returns the reference total")
    }),
  ])
}
