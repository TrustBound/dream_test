import dream_test/gherkin/types.{DataTable}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult} as _

pub fn data_table_holds_rows() -> Result(AssertionResult, String) {
  DataTable(rows: [["name", "email"], ["Alice", "alice@test.com"]])
  |> should
  |> match_equal(
    DataTable(rows: [["name", "email"], ["Alice", "alice@test.com"]]),
  )
  |> require_match("expected DataTable to be constructible")
}
