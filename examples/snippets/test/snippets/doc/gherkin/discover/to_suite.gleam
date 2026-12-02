import dream_test/gherkin/discover.{features, to_suite, with_registry}
import dream_test/gherkin/steps.{type StepRegistry}
import dream_test/suite.{type TestSuite}

pub fn cart_features(steps: StepRegistry(state)) -> TestSuite {
  // Discover and load all .feature files
  features("test/*.feature")
  |> with_registry(steps)
  |> to_suite("cart_features")
}
