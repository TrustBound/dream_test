//// Core types for the shopping cart domain.

import gleam/dict.{type Dict}
import gleam/option.{type Option}

/// A product that can be added to the cart
pub type Product {
  /// The catalog identifier, display name and unit price.
  Product(id: String, name: String, price: Float)
}

/// An item in the cart (product + quantity)
pub type CartItem {
  /// The quantity of one product in the cart.
  CartItem(product: Product, quantity: Int)
}

/// A discount that can be applied to the cart
pub type Discount {
  /// Reduce the subtotal by the given percentage.
  PercentOff(percent: Float)
  /// Subtract a fixed amount from the subtotal.
  FixedAmount(amount: Float)
  /// Give free units of one product for each qualifying purchase.
  BuyXGetYFree(buy: Int, get_free: Int, product_id: String)
}

/// The shopping cart itself
pub type Cart {
  /// The current items by product ID and any active discount.
  Cart(items: Dict(String, CartItem), discount: Option(Discount))
}

/// Errors that can occur during cart operations
pub type CartError {
  /// No item in the cart has the requested ID.
  ProductNotFound
  /// The operation does not allow this quantity.
  InvalidQuantity
  /// Checkout needs at least one item.
  CartEmpty
  /// The requested quantity exceeds the available stock.
  InsufficientStock
  /// The cart does not meet the discount conditions.
  DiscountNotApplicable
}

/// Checkout result containing the final order details
pub type CheckoutResult {
  /// The final prices and purchased items after checkout.
  CheckoutResult(
    items: List(CartItem),
    subtotal: Float,
    discount: Float,
    total: Float,
  )
}
