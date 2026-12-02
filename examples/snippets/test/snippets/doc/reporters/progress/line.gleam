import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/reporters/progress.{RunStartedProgress, line, new}
import dream_test/types.{type AssertionResult}
import gleam/string.{starts_with}

pub fn started_line_shows_an_empty_bar() -> Result(AssertionResult, String) {
  line(new(), RunStartedProgress(total: 4))
  |> starts_with("\r0/4 [")
  |> should
  |> be_equal(True)
  |> or_fail_with("expected an empty bar for 4 tests")
}
