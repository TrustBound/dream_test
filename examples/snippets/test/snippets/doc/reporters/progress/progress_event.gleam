import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/progress.{RunFinishedProgress, line, new}
import dream_test/types.{type AssertionResult}
import gleam/string.{ends_with}

pub fn finished_line_ends_the_bar() -> Result(AssertionResult, String) {
  line(
    new(),
    RunFinishedProgress(
      completed: 4,
      total: 4,
      teardown_failed: 0,
      setup_stopped: 0,
    ),
  )
  |> ends_with("\n")
  |> should
  |> match_equal(True)
  |> require_match("expected the last line to end the bar")
}
