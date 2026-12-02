//// Shopping Cart — Gherkin BDD Example
////
//// Run with: gleam test

import dream_test/reporters/bdd.{color}
import dream_test/reporters/progress
import dream_test/runner.{
  exit_on_failure, progress_reporter, results_reporters, run,
}
import features/shopping_cart as shopping_cart_feature
import features/shopping_cart_file as shopping_cart_file_feature
import gleam/io.{println}

pub fn main() {
  println("")
  println("Shopping Cart — Gherkin BDD Example")
  println("====================================")
  println("")

  runner.new([shopping_cart_feature.tests(), shopping_cart_file_feature.tests()])
  |> progress_reporter(progress.new())
  |> results_reporters([bdd.new() |> color()])
  |> exit_on_failure()
  |> run()
}
