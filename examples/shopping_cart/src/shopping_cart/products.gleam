//// Sample product catalog for examples and testing.

import shopping_cart/types.{type Product, Product}

/// Return the catalog product for apple.
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/products.{apple}
///
/// pub fn demonstrate() {
///   apple().price
/// }
/// ```
pub fn apple() -> Product {
  Product(id: "apple", name: "Apple", price: 1.5)
}

/// Return the catalog product for banana.
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/products.{banana}
///
/// pub fn demonstrate() {
///   banana().price
/// }
/// ```
pub fn banana() -> Product {
  Product(id: "banana", name: "Banana", price: 0.75)
}

/// Return the catalog product for orange.
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/products.{orange}
///
/// pub fn demonstrate() {
///   orange().price
/// }
/// ```
pub fn orange() -> Product {
  Product(id: "orange", name: "Orange", price: 2.0)
}

/// Return the catalog product for milk.
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/products.{milk}
///
/// pub fn demonstrate() {
///   milk().price
/// }
/// ```
pub fn milk() -> Product {
  Product(id: "milk", name: "Milk", price: 3.5)
}

/// Return the catalog product for bread.
///
/// ## Example
///
/// ```gleam
/// import shopping_cart/products.{bread}
///
/// pub fn demonstrate() {
///   bread().price
/// }
/// ```
pub fn bread() -> Product {
  Product(id: "bread", name: "Bread", price: 2.5)
}
