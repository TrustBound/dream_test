import dream_test/file.{NotFound, delete, error_to_string, read, write}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/process.{unique_port}
import dream_test/types.{type AssertionResult}
import gleam/int.{to_string}
import gleam/result.{map_error, try}

pub fn deleted_file_is_not_found() -> Result(AssertionResult, String) {
  let path = temporary_path()

  // Setup: create the file, then delete it (no assertions during setup)
  use _ <- try(write(path, "hello") |> map_error(error_to_string))
  use _ <- try(delete(path) |> map_error(error_to_string))

  read(path)
  |> should
  |> match_equal(Error(NotFound(path)))
  |> require_match("expected deleted file to be NotFound")
}

fn temporary_path() -> String {
  "build/tmp/file_example_" <> to_string(unique_port()) <> ".txt"
}
