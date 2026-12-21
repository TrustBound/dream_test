import dream_test/file.{error_to_string, write}
import dream_test/matchers.{
  delete_snapshots_in_directory, match_equal, require_match, should,
}
import dream_test/types.{type AssertionResult}
import gleam/result.{map_error, try}

pub fn clear_two_snapshots() -> Result(AssertionResult, String) {
  let directory = "./build/doc_examples/clear_snapshots_in_directory_example"
  let first_snapshot = directory <> "/a.snap"
  let second_snapshot = directory <> "/b.snap"

  // Setup: create two snapshot files (no assertions during setup)
  use _ <- try(write(first_snapshot, "a") |> map_error(error_to_string))
  use _ <- try(write(second_snapshot, "b") |> map_error(error_to_string))

  delete_snapshots_in_directory(directory)
  |> should
  |> match_equal(Ok(2))
  |> require_match("expected two deleted snapshots")
}
