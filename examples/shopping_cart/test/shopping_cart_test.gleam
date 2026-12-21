//// Shopping Cart — Gherkin BDD Example
////
//// Run with: gleam test

import dream_test/reporters/bdd.{color}
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import features/shopping_cart as shopping_cart_feature
import features/shopping_cart_file as shopping_cart_file_feature
import gleam/io.{println}
import shopping_cart/cart_test
import shopping_cart/checkout_test
import shopping_cart/failure_demo_test
import shopping_cart/pricing_test
import shopping_cart/products_test

pub fn main() {
  println("")
  println("Shopping Cart — Gherkin BDD Example")
  println("====================================")
  println("")

  runner.new([
    shopping_cart_feature.tests(),
    shopping_cart_file_feature.tests(),
    cart_test.tests(),
    checkout_test.tests(),
    failure_demo_test.tests(),
    pricing_test.tests(),
    products_test.tests(),
  ])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new() |> color()])
  |> set_exit_on_failure()
  |> run()
}
