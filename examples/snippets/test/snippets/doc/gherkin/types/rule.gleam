import dream_test/gherkin/types.{Rule}
import dream_test/matchers.{match_equal, require_match, should}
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
  |> match_equal(
    Rule(
      name: "Stock",
      description: None,
      tags: [],
      background: None,
      scenarios: [],
    ),
  )
  |> require_match("expected Rule to be constructible")
}
