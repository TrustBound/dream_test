import dream_test/gherkin/discover.{features, load_feature_suite, set_registry}
import dream_test/gherkin/steps.{type StepRegistry}
import dream_test/suite.{type TestSuite}

pub fn cart_features(steps: StepRegistry(state)) -> TestSuite {
  // Discover and load all .feature files
  features("test/*.feature")
  |> set_registry(steps)
  |> load_feature_suite("cart_features")
}
