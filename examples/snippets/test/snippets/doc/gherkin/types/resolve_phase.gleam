import dream_test/gherkin/types.{And, GivenPhase, find_phase}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult} as _
import gleam/option.{Some}

pub fn and_after_given_is_a_given_step() -> Result(AssertionResult, String) {
  find_phase(keyword: And, previous: Some(GivenPhase))
  |> should
  |> match_equal(Ok(GivenPhase))
  |> require_match("expected And after Given to be a Given step")
}
