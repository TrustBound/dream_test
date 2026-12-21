import dream_test/gherkin/parser.{parse_string}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn minimal_feature_is_named_demo() -> Result(AssertionResult, String) {
  let content =
    "@smoke\n"
    <> "Feature: Demo\n"
    <> "\n"
    <> "  Scenario: One\n"
    <> "    Given a thing\n"

  let assert Ok(feature) = parse_string(content)

  feature.name
  |> should
  |> match_equal("Demo")
  |> require_match("expected feature name Demo")
}
