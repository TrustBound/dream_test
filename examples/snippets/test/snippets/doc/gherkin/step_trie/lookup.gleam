import dream_test/gherkin/step_trie.{
  CapturedFloat, StepMatch, format_definition_error, insert, lookup, new,
}
import dream_test/gherkin/types.{ThenPhase}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult} as _
import gleam/option.{Some}
import gleam/result.{map_error, try}

pub fn total_usd_captures_a_float() -> Result(AssertionResult, String) {
  use trie <- try(
    new()
    |> insert(
      phase: ThenPhase,
      pattern: "the total is ${float}USD",
      handler: "total_usd",
    )
    |> map_error(format_definition_error),
  )

  lookup(trie, ThenPhase, "the total is $19.99USD")
  |> should
  |> match_equal(
    Some(
      StepMatch(handler: "total_usd", captures: [
        CapturedFloat(19.99),
      ]),
    ),
  )
  |> require_match("expected float capture for $19.99USD")
}
