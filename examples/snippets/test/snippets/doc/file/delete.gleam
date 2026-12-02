import dream_test/file.{NotFound, delete, error_to_string, read, write}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/process.{unique_port}
import dream_test/types.{type AssertionResult}
import gleam/int.{to_string}
import gleam/result.{map_error, try}

fn temporary_path() -> String {
  "build/tmp/file_example_" <> to_string(unique_port()) <> ".txt"
}

pub fn deleted_file_is_not_found() -> Result(AssertionResult, String) {
  let path = temporary_path()

  // Setup: create the file, then delete it (no assertions during setup)
  use _ <- try(write(path, "hello") |> map_error(error_to_string))
  use _ <- try(delete(path) |> map_error(error_to_string))

  read(path)
  |> should
  |> be_equal(Error(NotFound(path)))
  |> or_fail_with("expected deleted file to be NotFound")
}
