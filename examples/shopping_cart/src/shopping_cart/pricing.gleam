//// Pricing calculations: subtotals, discounts, and totals.

import gleam/dict.{get, has_key, values}
import gleam/float.{min}
import gleam/int.{to_float}
import gleam/option.{None, Some}
import shopping_cart/types.{
  type Cart, type CartError, type CartItem, type Discount, BuyXGetYFree, Cart,
  DiscountNotApplicable, FixedAmount, PercentOff,
}

// ============================================================================
// Subtotal
// ============================================================================

/// Calculate the subtotal (before discounts)
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/types.{type Cart}
/// import shopping_cart/pricing.{subtotal}
///
/// pub fn demonstrate(cart: Cart) {
///   subtotal(cart)
/// }
/// ```
pub fn subtotal(cart: Cart) -> Float {
  cart.items
  |> values()
  |> get_item_subtotal(0.0)
}

// ============================================================================
// Discounts
// ============================================================================

/// Apply a discount to the cart
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/types.{type Cart, PercentOff}
/// import shopping_cart/pricing.{apply_discount}
///
/// pub fn demonstrate(cart: Cart) {
///   apply_discount(cart, PercentOff(10.0))
/// }
/// ```
pub fn apply_discount(
  cart: Cart,
  discount: Discount,
) -> Result(Cart, CartError) {
  case discount {
    BuyXGetYFree(_, _, product_id) -> {
      apply_product_discount(cart, discount, product_id)
    }
    _ -> Ok(Cart(..cart, discount: Some(discount)))
  }
}

/// Remove any applied discount
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/types.{type Cart}
/// import shopping_cart/pricing.{remove_discount}
///
/// pub fn demonstrate(cart: Cart) {
///   remove_discount(cart)
/// }
/// ```
pub fn remove_discount(cart: Cart) -> Cart {
  Cart(..cart, discount: None)
}

/// Calculate the discount amount
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/types.{type Cart}
/// import shopping_cart/pricing.{get_discount_amount}
///
/// pub fn demonstrate(cart: Cart) {
///   get_discount_amount(cart)
/// }
/// ```
pub fn get_discount_amount(cart: Cart) -> Float {
  let sub = subtotal(cart)
  get_discount_for_subtotal(cart, sub)
}

// ============================================================================
// Total
// ============================================================================

/// Calculate the final total (after discounts)
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/types.{type Cart}
/// import shopping_cart/pricing.{total}
///
/// pub fn demonstrate(cart: Cart) {
///   total(cart)
/// }
/// ```
pub fn total(cart: Cart) -> Float {
  subtotal(cart) -. get_discount_amount(cart)
}

fn get_item_subtotal(items: List(CartItem), collected: Float) -> Float {
  case items {
    [] -> collected
    [item, ..rest] -> {
      let item_total = item.product.price *. to_float(item.quantity)
      get_item_subtotal(rest, collected +. item_total)
    }
  }
}

fn apply_product_discount(
  cart: Cart,
  discount: Discount,
  product_id: String,
) -> Result(Cart, CartError) {
  case has_key(cart.items, product_id) {
    False -> Error(DiscountNotApplicable)
    True -> Ok(Cart(..cart, discount: Some(discount)))
  }
}

fn get_discount_for_subtotal(cart: Cart, sub: Float) -> Float {
  case cart.discount {
    None -> 0.0
    Some(PercentOff(percent)) -> sub *. { percent /. 100.0 }
    Some(FixedAmount(amount)) -> min(amount, sub)
    Some(BuyXGetYFree(buy, get_free, product_id)) -> {
      get_free_units_discount(cart, product_id, buy, get_free)
    }
  }
}

fn get_free_units_discount(
  cart: Cart,
  product_id: String,
  buy: Int,
  get_free: Int,
) -> Float {
  case get(cart.items, product_id) {
    Error(Nil) -> 0.0
    Ok(item) -> {
      let sets = item.quantity / { buy + get_free }
      let free_items = sets * get_free
      to_float(free_items) *. item.product.price
    }
  }
}
