import dream_test/gherkin/types.{Background, empty_background}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult} as _
import gleam/option.{None}

pub fn empty_background_has_no_steps() -> Result(AssertionResult, String) {
  empty_background()
  |> should
  |> match_equal(Background(name: "", description: None, steps: []))
  |> require_match("expected empty background")
}
