import dream_test/matchers.{match_equal, require_match, should}
import dream_test/timing.{format_duration_ms}
import dream_test/types.{type AssertionResult}

pub fn formats_forty_two_milliseconds() -> Result(AssertionResult, String) {
  // Arrange & Act
  let formatted = format_duration_ms(42)

  // Assert
  formatted
  |> should
  |> match_equal("42ms")
  |> require_match("expected 42ms")
}
