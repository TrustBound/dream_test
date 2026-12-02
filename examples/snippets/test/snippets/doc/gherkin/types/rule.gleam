import dream_test/gherkin/types.{Rule}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/types.{type AssertionResult} as _
import gleam/option.{None}

pub fn rule_holds_its_name() -> Result(AssertionResult, String) {
  Rule(
    name: "Stock",
    description: None,
    tags: [],
    background: None,
    scenarios: [],
  )
  |> should
  |> be_equal(
    Rule(
      name: "Stock",
      description: None,
      tags: [],
      background: None,
      scenarios: [],
    ),
  )
  |> or_fail_with("expected Rule to be constructible")
}
