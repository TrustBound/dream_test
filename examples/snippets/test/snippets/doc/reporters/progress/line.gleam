import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/progress.{RunStartedProgress, line, new}
import dream_test/types.{type AssertionResult}
import gleam/string.{starts_with}

pub fn started_line_shows_an_empty_bar() -> Result(AssertionResult, String) {
  line(new(), RunStartedProgress(total: 4))
  |> starts_with("\r0/4 [")
  |> should
  |> match_equal(True)
  |> require_match("expected an empty bar for 4 tests")
}
