import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import shopping_cart/cart.{new}
import shopping_cart/checkout.{checkout}
import shopping_cart/types.{CartEmpty}

pub fn tests() {
  describe("checkout", [
    it("rejects an empty order", fn() {
      // Act
      let actual = checkout(new())
      // Assert
      actual
      |> should
      |> match_equal(Error(CartEmpty))
      |> require_match("rejects an empty order")
    }),
  ])
}
