import dream_test/gherkin/types.{Then, parse_keyword}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult} as _
import gleam/option.{Some}

pub fn then_text_reads_as_then() -> Result(AssertionResult, String) {
  parse_keyword("Then")
  |> should
  |> match_equal(Some(Then))
  |> require_match("expected Some(Then)")
}
