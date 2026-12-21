//// Gherkin failures for the failure showcase example.

import dream_test/gherkin/discover.{features, load_feature_suite, set_registry}
import dream_test/gherkin/steps.{type StepContext, given, new, then, when}
import dream_test/matchers.{match_equal, require_match, should}

pub fn tests() {
  let registry =
    new(initial: 0)
    |> given("a counter at 0", step_counter_at_zero)
    |> when("I increment the counter", step_increment_counter)
    |> then("the counter should be 2", step_counter_should_be_two)
    |> then("the counter should be 1", step_counter_should_be_one)

  features("features/*.feature")
  |> set_registry(registry)
  |> load_feature_suite("Failure Showcase (gherkin)")
}

fn step_counter_at_zero(_count: Int, _context: StepContext) {
  Ok(0)
}

fn step_increment_counter(count: Int, _context: StepContext) {
  Ok(count + 1)
}

fn step_counter_should_be_two(count: Int, _context: StepContext) {
  count
  |> should
  |> match_equal(2)
  |> require_match("intentional gherkin failure: expected counter to be 2")
}

fn step_counter_should_be_one(count: Int, _context: StepContext) {
  count
  |> should
  |> match_equal(1)
  |> require_match("expected counter to be 1")
}
