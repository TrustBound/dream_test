import dream_test/gherkin/types.{ExamplesTable, empty_examples}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult} as _

pub fn empty_examples_have_no_rows() -> Result(AssertionResult, String) {
  empty_examples()
  |> should
  |> match_equal(ExamplesTable(headers: [], rows: []))
  |> require_match("expected empty examples table")
}
