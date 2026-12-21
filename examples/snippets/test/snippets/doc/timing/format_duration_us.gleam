import dream_test/matchers.{match_equal, require_match, should}
import dream_test/timing.{format_duration_us}
import dream_test/types.{type AssertionResult}

pub fn formats_half_a_millisecond() -> Result(AssertionResult, String) {
  format_duration_us(500)
  |> should
  |> match_equal("0.5ms")
  |> require_match("expected 0.5ms")
}
