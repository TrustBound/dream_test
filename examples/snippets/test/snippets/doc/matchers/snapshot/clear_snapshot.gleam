import dream_test/file.{error_to_string, write}
import dream_test/matchers.{delete_snapshot, match_equal, require_match, should}
import dream_test/types.{type AssertionResult}
import gleam/result.{map_error, try}

pub fn clear_snapshot_deletes_file() -> Result(AssertionResult, String) {
  let path = "./build/doc_examples/clear_snapshot_example.snap"

  // Setup: create a snapshot file (no assertions during setup)
  use _ <- try(write(path, "hello") |> map_error(error_to_string))

  delete_snapshot(path)
  |> should
  |> match_equal(Ok(Nil))
  |> require_match("expected clear_snapshot to succeed")
}
