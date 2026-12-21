//// Checkout operations.

import shopping_cart/cart.{is_empty, items}
import shopping_cart/pricing.{get_discount_amount, subtotal, total}
import shopping_cart/types.{
  type Cart, type CartError, type CheckoutResult, CartEmpty, CheckoutResult,
}

/// Attempt to checkout the cart
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/types.{type Cart}
/// import shopping_cart/checkout.{checkout}
///
/// pub fn demonstrate(cart: Cart) {
///   checkout(cart)
/// }
/// ```
pub fn checkout(cart: Cart) -> Result(CheckoutResult, CartError) {
  case is_empty(cart) {
    True -> Error(CartEmpty)
    False -> {
      Ok(CheckoutResult(
        items: items(cart),
        subtotal: subtotal(cart),
        discount: get_discount_amount(cart),
        total: total(cart),
      ))
    }
  }
}
