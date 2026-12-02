import dream_test/gherkin/types.{ExamplesTable, empty_examples}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/types.{type AssertionResult} as _

pub fn empty_examples_have_no_rows() -> Result(AssertionResult, String) {
  empty_examples()
  |> should
  |> be_equal(ExamplesTable(headers: [], rows: []))
  |> or_fail_with("expected empty examples table")
}
