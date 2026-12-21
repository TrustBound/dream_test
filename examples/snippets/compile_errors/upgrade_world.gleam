//// 2.x step code that 4.0.0 does not compile: the `world` module is
//// removed. The upgrade guide shows the compiler error, and the test in
//// `snippets/guides/upgrading_tests.gleam` compiles this file and checks it.

import dream_test/gherkin/steps.{type StepContext}
import dream_test/gherkin/world.{put}

/// Show the obsolete step context access diagnosed during the upgrade.
///
/// ## Example
///
/// ```gleam
/// import dream_test/gherkin/steps.{type StepContext}
/// import upgrade_world.{step_have_items}
///
/// pub fn demonstrate(step: StepContext) {
///   step_have_items(step)
/// }
/// ```
pub fn step_have_items(context: StepContext) {
  put(context.world, "cart", 3)
  Ok(Nil)
}
