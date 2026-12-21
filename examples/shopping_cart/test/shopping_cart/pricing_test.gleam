import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import shopping_cart/cart.{new}
import shopping_cart/pricing.{apply_discount}
import shopping_cart/types.{BuyXGetYFree, DiscountNotApplicable}

pub fn tests() {
  describe("pricing", [
    it("requires the discounted product in the cart", fn() {
      // Act
      let actual = apply_discount(new(), BuyXGetYFree(2, 1, "orange"))
      // Assert
      actual
      |> should
      |> match_equal(Error(DiscountNotApplicable))
      |> require_match("requires the discounted product in the cart")
    }),
  ])
}
