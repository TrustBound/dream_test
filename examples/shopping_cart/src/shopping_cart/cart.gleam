//// Cart lifecycle and item operations.

import gleam/dict.{delete, get, has_key, insert, values}
import gleam/option.{type Option, None, Some}
import shopping_cart/types.{
  type Cart, type CartError, type CartItem, type Product, Cart, CartItem,
  InvalidQuantity, ProductNotFound,
}

// ============================================================================
// Cart Lifecycle
// ============================================================================

/// Create a new empty cart
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/cart.{is_empty, new}
///
/// pub fn demonstrate() {
///   new() |> is_empty
/// }
/// ```
pub fn new() -> Cart {
  Cart(items: dict.new(), discount: None)
}

/// Check if the cart is empty
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/cart.{is_empty, new}
///
/// pub fn demonstrate() {
///   new() |> is_empty
/// }
/// ```
pub fn is_empty(cart: Cart) -> Bool {
  dict.is_empty(cart.items)
}

// ============================================================================
// Item Operations
// ============================================================================

/// Add a product to the cart with the specified quantity
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/products.{apple}
/// import shopping_cart/cart.{add_item, new}
///
/// pub fn demonstrate() {
///   new() |> add_item(apple(), 3)
/// }
/// ```
pub fn add_item(
  cart: Cart,
  product: Product,
  quantity: Int,
) -> Result(Cart, CartError) {
  case quantity > 0 {
    False -> Error(InvalidQuantity)
    True -> Ok(add_units(cart, product, quantity))
  }
}

/// Remove a product from the cart entirely
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/types.{type Cart}
/// import shopping_cart/cart.{remove_item}
///
/// pub fn demonstrate(cart: Cart) {
///   remove_item(cart, "apple")
/// }
/// ```
pub fn remove_item(cart: Cart, product_id: String) -> Result(Cart, CartError) {
  case has_key(cart.items, product_id) {
    False -> Error(ProductNotFound)
    True -> Ok(Cart(..cart, items: delete(cart.items, product_id)))
  }
}

/// Update the quantity of a product in the cart
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/types.{type Cart}
/// import shopping_cart/cart.{set_quantity}
///
/// pub fn demonstrate(cart: Cart) {
///   set_quantity(cart, "apple", 3)
/// }
/// ```
pub fn set_quantity(
  cart: Cart,
  product_id: String,
  quantity: Int,
) -> Result(Cart, CartError) {
  case quantity {
    0 -> remove_item(cart, product_id)
    q if q < 0 -> Error(InvalidQuantity)
    _ -> {
      set_item_quantity(cart, product_id, quantity)
    }
  }
}

/// Get a specific item from the cart
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/types.{type Cart}
/// import shopping_cart/cart.{get_item}
///
/// pub fn demonstrate(cart: Cart) {
///   get_item(cart, "apple")
/// }
/// ```
pub fn get_item(cart: Cart, product_id: String) -> Option(CartItem) {
  case get(cart.items, product_id) {
    Ok(item) -> Some(item)
    Error(Nil) -> None
  }
}

/// Get all items in the cart
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/types.{type Cart}
/// import shopping_cart/cart.{items}
///
/// pub fn demonstrate(cart: Cart) {
///   items(cart)
/// }
/// ```
pub fn items(cart: Cart) -> List(CartItem) {
  values(cart.items)
}

/// Get the total number of items in the cart (sum of quantities)
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/types.{type Cart}
/// import shopping_cart/cart.{count_items}
///
/// pub fn demonstrate(cart: Cart) {
///   count_items(cart)
/// }
/// ```
pub fn count_items(cart: Cart) -> Int {
  cart.items
  |> values()
  |> count_cart_items(0)
}

fn count_cart_items(items: List(CartItem), collected: Int) -> Int {
  case items {
    [] -> collected
    [item, ..rest] -> count_cart_items(rest, collected + item.quantity)
  }
}

fn add_units(cart: Cart, product: Product, quantity: Int) -> Cart {
  let count = case get(cart.items, product.id) {
    Ok(existing) -> existing.quantity + quantity
    Error(Nil) -> quantity
  }
  Cart(..cart, items: insert(cart.items, product.id, CartItem(product, count)))
}

fn set_item_quantity(
  cart: Cart,
  product_id: String,
  quantity: Int,
) -> Result(Cart, CartError) {
  case get(cart.items, product_id) {
    Error(Nil) -> Error(ProductNotFound)
    Ok(item) -> {
      let updated = CartItem(..item, quantity: quantity)
      Ok(Cart(..cart, items: insert(cart.items, product_id, updated)))
    }
  }
}
