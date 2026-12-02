//// Checkout operations.

import shopping_cart/cart.{is_empty, items}
import shopping_cart/pricing.{discount_amount, subtotal, total}
import shopping_cart/types.{
  type Cart, type CartError, type CheckoutResult, CartEmpty, CheckoutResult,
}

/// Attempt to checkout the cart
pub fn checkout(cart: Cart) -> Result(CheckoutResult, CartError) {
  case is_empty(cart) {
    True -> Error(CartEmpty)
    False -> {
      Ok(CheckoutResult(
        items: items(cart),
        subtotal: subtotal(cart),
        discount: discount_amount(cart),
        total: total(cart),
      ))
    }
  }
}
