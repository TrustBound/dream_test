//// Discount application steps.

import dream_test/gherkin/steps.{
  type StepContext, type StepRegistry, format_step_error, get_float, get_int,
  when,
}
import gleam/int.{to_float}
import gleam/option.{Some}
import gleam/result.{map_error, try}
import shopping_cart/pricing
import shopping_cart/types.{type Discount, FixedAmount, PercentOff}
import steps/cart.{format_cart_error}
import steps/cart_state.{type CartState, CartState}

// ============================================================================
// Step Registration
// ============================================================================

pub fn register(registry: StepRegistry(CartState)) -> StepRegistry(CartState) {
  registry
  |> when("I apply a {int}% discount", step_apply_percent_discount)
  |> when("I apply a ${float} discount", step_apply_fixed_discount)
}

// ============================================================================
// Step Implementations
// ============================================================================

fn step_apply_percent_discount(
  state: CartState,
  context: StepContext,
) -> Result(CartState, String) {
  use percent <- try(
    get_int(context.captures, 0) |> map_error(format_step_error),
  )
  Ok(apply_discount(state, PercentOff(to_float(percent))))
}

fn step_apply_fixed_discount(
  state: CartState,
  context: StepContext,
) -> Result(CartState, String) {
  use amount <- try(
    get_float(context.captures, 0) |> map_error(format_step_error),
  )
  Ok(apply_discount(state, FixedAmount(amount)))
}

// ============================================================================
// Helpers
// ============================================================================

fn apply_discount(state: CartState, discount: Discount) -> CartState {
  case pricing.apply_discount(state.cart, discount) {
    Ok(updated) -> CartState(..state, cart: updated)
    Error(cause) ->
      CartState(..state, last_error: Some(format_cart_error(cause)))
  }
}
