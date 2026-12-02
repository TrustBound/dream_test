import dream_test/file.{NotFound}
import dream_test/gherkin/parser.{UnreadableFeatureFile, parse_file}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/types.{type AssertionResult}

pub fn missing_file_is_unreadable() -> Result(AssertionResult, String) {
  parse_file("test/missing.feature")
  |> should
  |> be_equal(
    Error(UnreadableFeatureFile(error: NotFound("test/missing.feature"))),
  )
  |> or_fail_with("expected an unreadable file error")
}
