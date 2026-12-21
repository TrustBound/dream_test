//// Shopping Cart feature loaded from `.feature` files on disk.
////
//// This example intentionally keeps the Gherkin `.feature` file(s) in
//// `features/` so you can see the full file-based workflow.

import dream_test/gherkin/discover.{features, load_feature_suite, set_registry}
import dream_test/gherkin/steps.{new}
import dream_test/suite.{type TestSuite}
import steps/assertions
import steps/cart
import steps/cart_state.{initial}
import steps/checkout
import steps/discount

pub fn tests() -> TestSuite {
  let registry =
    new(initial: initial())
    |> cart.register()
    |> discount.register()
    |> checkout.register()
    |> assertions.register()

  features("features/*.feature")
  |> set_registry(registry)
  |> load_feature_suite("Feature files")
}
