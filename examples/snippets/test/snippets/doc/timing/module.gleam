import dream_test/matchers.{match_equal, require_match, should}
import dream_test/timing.{format_duration_ms}
import dream_test/types.{type AssertionResult}

pub fn formats_one_and_a_half_seconds() -> Result(AssertionResult, String) {
  format_duration_ms(1500)
  |> should
  |> match_equal("1.5s")
  |> require_match("expected 1.5s")
}
