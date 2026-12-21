//// The failing cart feature, loaded from a `.feature` file, so each
//// failure names the file and the line of its step. `tests` checks that
//// every scenario fails, so test discovery does not run this feature as a
//// test.

import dream_test/gherkin/parser.{parse_file}
import dream_test/gherkin/steps.{type StepContext, build_feature_suite, when}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/summary.{count}
import dream_test/runner.{new, run, silent}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import snippets/guides/gherkin_cart_steps.{cart_steps}

pub fn failing_feature_file() -> TestSuite {
  let registry =
    cart_steps()
    |> when("the cart breaks", break_cart)
  let assert Ok(feature) =
    parse_file("test/features/shopping_cart_failures.feature")
  build_feature_suite(registry: registry, feature: feature)
}

pub fn tests() {
  describe("The failing cart feature file", [
    it("fails every scenario", fn() {
      // Act
      let report =
        new([failing_feature_file()])
        |> silent()
        |> run()

      // Assert
      count(report).failed
      |> should
      |> match_equal(3)
      |> require_match(
        "a failing check, an undefined step and a crash should fail",
      )
    }),
  ])
}

fn break_cart(_cart: Int, _context: StepContext) -> Result(Int, String) {
  panic as "the cart broke"
}
