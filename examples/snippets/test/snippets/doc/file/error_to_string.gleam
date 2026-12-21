import dream_test/file.{NotFound, error_to_string}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn not_found_names_the_path() -> Result(AssertionResult, String) {
  error_to_string(NotFound("/x"))
  |> should
  |> match_equal("File not found: /x")
  |> require_match("expected NotFound formatting")
}
