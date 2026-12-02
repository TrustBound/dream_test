import dream_test/gherkin/types.{CapturedFloat, StepMatch, ThenPhase}
import dream_test/internal/gherkin/step_trie.{insert, lookup, new}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/types.{type AssertionResult} as _
import gleam/option.{Some}
import gleam/result.{try}

pub fn total_usd_captures_a_float() -> Result(AssertionResult, String) {
  use trie <- try(
    new()
    |> insert(
      phase: ThenPhase,
      pattern: "the total is ${float}USD",
      handler: "total_usd",
    ),
  )

  lookup(trie, ThenPhase, "the total is $19.99USD")
  |> should
  |> be_equal(
    Some(
      StepMatch(handler: "total_usd", captures: [
        CapturedFloat(19.99),
      ]),
    ),
  )
  |> or_fail_with("expected float capture for $19.99USD")
}
