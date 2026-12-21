//// A test module whose `tests()` returns a Gherkin suite from a
//// `.feature` file, for discovery. Each test of the suite has the path of
//// the `.feature` file as its source.

import dream_test/gherkin/discover.{features, to_suite, with_registry}
import dream_test/gherkin/steps.{type StepContext, given, new}

pub fn tests() {
  features("test/discovery_fixtures/feature_suite.feature")
  |> with_registry(given(new(Nil), "a step", pass))
  |> to_suite("feature_suite")
}

fn pass(state: Nil, _context: StepContext) -> Result(Nil, String) {
  Ok(state)
}
