//// Cart setup and manipulation steps.

import dream_test/gherkin/steps.{
  type StepContext, type StepRegistry, format_step_error, get_int, get_string,
  given, when,
}
import gleam/option.{None, Some}
import gleam/result.{map_error, try}
import gleam/string.{lowercase}
import shopping_cart/cart.{add_item, new, remove_item, set_quantity}
import shopping_cart/products.{apple, banana, bread, milk, orange}
import shopping_cart/types.{
  type CartError, type Product, CartEmpty, DiscountNotApplicable,
  InsufficientStock, InvalidQuantity, Product, ProductNotFound,
}
import steps/cart_state.{type CartState, CartState}

// ============================================================================
// Step Registration
// ============================================================================

pub fn register(registry: StepRegistry(CartState)) -> StepRegistry(CartState) {
  registry
  |> given("I have an empty cart", step_empty_cart)
  |> given("I add {int} {word} to the cart", step_add_product)
  |> when("I add {int} {word} to the cart", step_add_product)
  |> when("I try to add {int} {word} to the cart", step_try_add_product)
  |> when("I update the {word} quantity to {int}", step_update_quantity)
  |> when("I remove {word} from the cart", step_remove_product)
}

pub fn format_cart_error(error: CartError) -> String {
  case error {
    InvalidQuantity -> "invalid quantity"
    ProductNotFound -> "product not found"
    DiscountNotApplicable -> "discount not applicable"
    CartEmpty -> "cart empty"
    InsufficientStock -> "insufficient stock"
  }
}

// ============================================================================
// Step Implementations
// ============================================================================

fn step_empty_cart(
  state: CartState,
  _context: StepContext,
) -> Result(CartState, String) {
  Ok(CartState(..state, cart: new()))
}

fn step_add_product(
  state: CartState,
  context: StepContext,
) -> Result(CartState, String) {
  use quantity <- try(
    get_int(context.captures, 0) |> result.map_error(format_step_error),
  )
  use product_name <- try(
    get_string(context.captures, 1) |> result.map_error(format_step_error),
  )
  use updated <- try(
    add_item(state.cart, lookup_product(product_name), quantity)
    |> map_error(format_cart_error),
  )
  Ok(CartState(..state, cart: updated))
}

fn step_try_add_product(
  state: CartState,
  context: StepContext,
) -> Result(CartState, String) {
  use quantity <- try(
    get_int(context.captures, 0) |> result.map_error(format_step_error),
  )
  use product_name <- try(
    get_string(context.captures, 1) |> result.map_error(format_step_error),
  )
  case add_item(state.cart, lookup_product(product_name), quantity) {
    Ok(updated) -> Ok(CartState(..state, cart: updated, last_error: None))
    Error(error) ->
      Ok(CartState(..state, last_error: Some(format_cart_error(error))))
  }
}

fn step_update_quantity(
  state: CartState,
  context: StepContext,
) -> Result(CartState, String) {
  use product_name <- try(
    get_string(context.captures, 0) |> result.map_error(format_step_error),
  )
  use quantity <- try(
    get_int(context.captures, 1) |> result.map_error(format_step_error),
  )
  case set_quantity(state.cart, normalize_product_id(product_name), quantity) {
    Ok(updated) -> Ok(CartState(..state, cart: updated))
    Error(cause) ->
      Ok(CartState(..state, last_error: Some(format_cart_error(cause))))
  }
}

fn step_remove_product(
  state: CartState,
  context: StepContext,
) -> Result(CartState, String) {
  use product_name <- try(
    get_string(context.captures, 0) |> result.map_error(format_step_error),
  )
  case remove_item(state.cart, normalize_product_id(product_name)) {
    Ok(updated) -> Ok(CartState(..state, cart: updated))
    Error(cause) ->
      Ok(CartState(..state, last_error: Some(format_cart_error(cause))))
  }
}

// ============================================================================
// Helpers
// ============================================================================

fn lookup_product(name: String) -> Product {
  case lowercase(name) {
    "apple" | "apples" -> apple()
    "banana" | "bananas" -> banana()
    "orange" | "oranges" -> orange()
    "milk" -> milk()
    "bread" -> bread()
    _ -> Product(id: name, name: name, price: 1.0)
  }
}

fn normalize_product_id(name: String) -> String {
  case lowercase(name) {
    "apples" -> "apple"
    "bananas" -> "banana"
    "oranges" -> "orange"
    other -> other
  }
}
