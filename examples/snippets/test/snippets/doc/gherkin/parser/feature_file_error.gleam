import dream_test/file.{NotFound}
import dream_test/gherkin/parser.{UnreadableFeatureFile, parse_file}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn missing_file_is_unreadable() -> Result(AssertionResult, String) {
  parse_file("test/missing.feature")
  |> should
  |> match_equal(
    Error(UnreadableFeatureFile(error: NotFound("test/missing.feature"))),
  )
  |> require_match("expected an unreadable file error")
}
