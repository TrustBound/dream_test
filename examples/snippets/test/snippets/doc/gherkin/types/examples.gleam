import dream_test/gherkin/types.{Examples, ExamplesTable}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult} as _
import gleam/option.{None, Some}

pub fn examples_hold_a_table() -> Result(AssertionResult, String) {
  let table = ExamplesTable(headers: ["quantity"], rows: [["1"]])

  Examples(name: "Small", description: None, tags: ["fast"], table: Some(table))
  |> should
  |> match_equal(Examples(
    name: "Small",
    description: None,
    tags: ["fast"],
    table: Some(table),
  ))
  |> require_match("expected Examples to be constructible")
}
