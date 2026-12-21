import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/progress.{RunStartedProgress, render}
import dream_test/types.{type AssertionResult}

pub fn started_render_is_an_empty_bar() -> Result(AssertionResult, String) {
  render(30, RunStartedProgress(total: 10))
  |> should
  |> match_equal("0/10 [░░░░░░░░░░░░░░░░░░░] 0% ")
  |> require_match("expected an empty bar for 10 tests")
}
