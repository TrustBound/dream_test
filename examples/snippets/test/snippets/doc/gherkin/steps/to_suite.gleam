import dream_test/gherkin/steps.{
  type StepRegistry, Feature, Group, Node, build_suite,
}
import dream_test/gherkin/types as gherkin_types
import dream_test/matchers.{succeed}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type AssertionResult}
import dream_test/unit_context.{it}

pub fn shop_suite(
  steps steps: StepRegistry(Int),
  cart cart: gherkin_types.Feature,
  invoice invoice: gherkin_types.Feature,
) -> TestSuite {
  build_suite(registry: steps, name: "Shop", tags: [], tests: [
    Feature(cart),
    Group(name: "Billing", tags: ["billing"], tests: [
      Feature(invoice),
    ]),
    Node(it("the server answers", answers)),
  ])
}

fn answers(_count: Int) -> Result(AssertionResult, String) {
  // Act
  let outcome = succeed()

  // Assert
  Ok(outcome)
}
