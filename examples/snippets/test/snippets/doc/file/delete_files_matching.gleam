import dream_test/file.{delete_files_matching, error_to_string, write}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/process.{unique_port}
import dream_test/types.{type AssertionResult}
import gleam/int.{to_string}
import gleam/result.{map_error, try}

pub fn deletes_two_snapshots() -> Result(AssertionResult, String) {
  let directory = "build/tmp/file_example_" <> to_string(unique_port())
  let first_snapshot = directory <> "/a.snap"
  let second_snapshot = directory <> "/b.snap"
  let kept_file = directory <> "/keep.txt"

  // Setup: create 2 matching files and 1 non-matching file
  use _ <- try(write(first_snapshot, "a") |> map_error(error_to_string))
  use _ <- try(write(second_snapshot, "b") |> map_error(error_to_string))
  use _ <- try(write(kept_file, "keep") |> map_error(error_to_string))

  delete_files_matching(directory, ".snap")
  |> should
  |> be_equal(Ok(2))
  |> or_fail_with("expected two deleted snapshots")
}
