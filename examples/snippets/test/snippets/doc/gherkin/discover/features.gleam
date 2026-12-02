import dream_test/gherkin/discover.{type FeatureDiscovery, features}

pub fn feature_files() -> FeatureDiscovery {
  features("test/*.feature")
}
