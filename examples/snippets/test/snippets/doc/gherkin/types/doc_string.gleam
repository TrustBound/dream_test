import dream_test/gherkin/types.{DocString}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult} as _
import gleam/option.{Some}

pub fn doc_string_holds_json() -> Result(AssertionResult, String) {
  DocString(content: "{\"name\":\"example\"}", content_type: Some("json"))
  |> should
  |> match_equal(DocString(
    content: "{\"name\":\"example\"}",
    content_type: Some("json"),
  ))
  |> require_match("expected DocString to be constructible")
}
