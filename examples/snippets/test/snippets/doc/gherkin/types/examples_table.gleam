import dream_test/gherkin/types.{ExamplesTable}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult} as _

pub fn examples_table_holds_rows() -> Result(AssertionResult, String) {
  ExamplesTable(headers: ["quantity"], rows: [["1"], ["5"]])
  |> should
  |> match_equal(ExamplesTable(headers: ["quantity"], rows: [["1"], ["5"]]))
  |> require_match("expected ExamplesTable to be constructible")
}
