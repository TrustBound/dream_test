//// Checkout steps.

import dream_test/gherkin/steps.{type StepContext, type StepRegistry, when}
import shopping_cart/checkout
import shopping_cart/types.{type CartError, type CheckoutResult, CartEmpty}
import steps/cart_state.{
  type CartState, type Checkout, CartState, CheckedOut, CheckoutFailed,
}

// ============================================================================
// Step Registration
// ============================================================================

pub fn register(registry: StepRegistry(CartState)) -> StepRegistry(CartState) {
  registry
  |> when("I checkout", step_checkout)
}

// ============================================================================
// Step Implementations
// ============================================================================

fn step_checkout(
  state: CartState,
  _context: StepContext,
) -> Result(CartState, String) {
  Ok(
    CartState(
      ..state,
      checkout: checkout_outcome(checkout.checkout(state.cart)),
    ),
  )
}

fn checkout_outcome(result: Result(CheckoutResult, CartError)) -> Checkout {
  case result {
    Ok(checkout_result) -> CheckedOut(checkout_result)
    Error(CartEmpty) -> CheckoutFailed("cart is empty")
    Error(_) -> CheckoutFailed("checkout failed")
  }
}
