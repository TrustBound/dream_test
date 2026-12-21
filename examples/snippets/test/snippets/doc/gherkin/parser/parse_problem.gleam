import dream_test/gherkin/parser.{MissingPreviousStep, ParseError, parse_string}
import dream_test/gherkin/types.{And} as _
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn and_without_a_previous_step_fails() -> Result(AssertionResult, String) {
  parse_string("Feature: F\n  Scenario: S\n    And a step\n")
  |> should
  |> match_equal(
    Error(ParseError(
      line: 3,
      problem: MissingPreviousStep(keyword: And, text: "a step"),
    )),
  )
  |> require_match("expected a missing previous step error")
}
