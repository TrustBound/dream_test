//// Assertion/verification steps (Then steps).

import dream_test/gherkin/steps.{
  type StepContext, type StepRegistry, format_step_error, get_float, get_int,
  get_string, then,
}
import dream_test/matchers.{
  match_equal, match_true, require_match, should, succeed,
}
import dream_test/types.{type AssertionResult}
import gleam/float
import gleam/int
import gleam/option.{Some}
import gleam/result.{map_error, try}
import shopping_cart/cart.{count_items}
import shopping_cart/pricing.{get_discount_amount, subtotal, total}
import steps/cart_state.{
  type CartState, CheckedOut, CheckoutFailed, NotCheckedOut,
}

// ============================================================================
// Step Registration
// ============================================================================

pub fn register(registry: StepRegistry(CartState)) -> StepRegistry(CartState) {
  registry
  |> then("the cart should contain {int} items", step_verify_item_count)
  |> then("the subtotal should be ${float}", step_verify_subtotal)
  |> then("the discount should be ${float}", step_verify_discount)
  |> then("the total should be ${float}", step_verify_total)
  |> then("the checkout should succeed", step_verify_checkout_success)
  |> then(
    "the checkout should fail with {string}",
    step_verify_checkout_failure,
  )
  |> then("the order total should be ${float}", step_verify_order_total)
  |> then(
    "the operation should fail with {string}",
    step_verify_operation_failure,
  )
}

// ============================================================================
// Step Implementations
// ============================================================================

fn step_verify_item_count(
  state: CartState,
  context: StepContext,
) -> Result(AssertionResult, String) {
  use expected <- try(
    get_int(context.captures, 0) |> map_error(format_step_error),
  )
  count_items(state.cart)
  |> should
  |> match_equal(expected)
  |> require_match(
    "Cart should contain " <> int.to_string(expected) <> " items",
  )
}

fn step_verify_subtotal(
  state: CartState,
  context: StepContext,
) -> Result(AssertionResult, String) {
  use expected <- try(
    get_float(context.captures, 0) |> map_error(format_step_error),
  )
  floats_equal(subtotal(state.cart), expected)
  |> should
  |> match_true()
  |> require_match("Subtotal should be $" <> float.to_string(expected))
}

fn step_verify_discount(
  state: CartState,
  context: StepContext,
) -> Result(AssertionResult, String) {
  use expected <- try(
    get_float(context.captures, 0) |> map_error(format_step_error),
  )
  floats_equal(get_discount_amount(state.cart), expected)
  |> should
  |> match_true()
  |> require_match("Discount should be $" <> float.to_string(expected))
}

fn step_verify_total(
  state: CartState,
  context: StepContext,
) -> Result(AssertionResult, String) {
  use expected <- try(
    get_float(context.captures, 0) |> map_error(format_step_error),
  )
  floats_equal(total(state.cart), expected)
  |> should
  |> match_true()
  |> require_match("Total should be $" <> float.to_string(expected))
}

fn step_verify_checkout_success(
  state: CartState,
  _context: StepContext,
) -> Result(AssertionResult, String) {
  case state.checkout {
    CheckedOut(_) -> Ok(succeed())
    NotCheckedOut -> Error("No checkout result found")
    CheckoutFailed(reason) -> Error("Checkout failed: " <> reason)
  }
}

fn step_verify_checkout_failure(
  state: CartState,
  context: StepContext,
) -> Result(AssertionResult, String) {
  use expected_error <- try(
    get_string(context.captures, 0) |> map_error(format_step_error),
  )
  state.checkout
  |> should
  |> match_equal(CheckoutFailed(expected_error))
  |> require_match("Checkout should fail with: " <> expected_error)
}

fn step_verify_order_total(
  state: CartState,
  context: StepContext,
) -> Result(AssertionResult, String) {
  use expected <- try(
    get_float(context.captures, 0) |> map_error(format_step_error),
  )
  assert_order_total(state, expected)
}

fn step_verify_operation_failure(
  state: CartState,
  context: StepContext,
) -> Result(AssertionResult, String) {
  use expected_error <- try(
    get_string(context.captures, 0) |> map_error(format_step_error),
  )
  state.last_error
  |> should
  |> match_equal(Some(expected_error))
  |> require_match("Operation should fail with: " <> expected_error)
}

// ============================================================================
// Helpers
// ============================================================================

fn floats_equal(a: Float, b: Float) -> Bool {
  let diff = case a -. b {
    d if d <. 0.0 -> 0.0 -. d
    d -> d
  }
  diff <. 0.01
}

fn assert_order_total(
  state: CartState,
  expected: Float,
) -> Result(AssertionResult, String) {
  case state.checkout {
    CheckedOut(the_checkout) ->
      floats_equal(the_checkout.total, expected)
      |> should
      |> match_true()
      |> require_match("Order total should be $" <> float.to_string(expected))
    NotCheckedOut -> Error("No checkout result found")
    CheckoutFailed(reason) -> Error("Checkout failed: " <> reason)
  }
}
