import dream_test/gherkin/types.{WhenPhase, phase_to_string}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult} as _

pub fn when_phase_reads_as_when() -> Result(AssertionResult, String) {
  phase_to_string(WhenPhase)
  |> should
  |> match_equal("When")
  |> require_match("expected When")
}
