import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import shopping_cart/cart.{add_item, new}
import shopping_cart/products.{apple}
import shopping_cart/types.{InvalidQuantity}

pub fn tests() {
  describe("cart", [
    it("rejects zero units on insert", fn() {
      // Act
      let actual = new() |> add_item(apple(), 0)
      // Assert
      actual
      |> should
      |> match_equal(Error(InvalidQuantity))
      |> require_match("rejects zero units on insert")
    }),
  ])
}
