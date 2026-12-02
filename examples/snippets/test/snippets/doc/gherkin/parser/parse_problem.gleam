import dream_test/gherkin/parser.{MissingPreviousStep, ParseError, parse_string}
import dream_test/gherkin/types.{And} as _
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/types.{type AssertionResult}

pub fn and_without_a_previous_step_fails() -> Result(AssertionResult, String) {
  parse_string("Feature: F\n  Scenario: S\n    And a step\n")
  |> should
  |> be_equal(
    Error(ParseError(
      line: 3,
      problem: MissingPreviousStep(keyword: And, text: "a step"),
    )),
  )
  |> or_fail_with("expected a missing previous step error")
}
