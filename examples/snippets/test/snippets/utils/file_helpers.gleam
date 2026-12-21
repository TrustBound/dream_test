import dream_test/file.{
  NotFound, delete, delete_files_matching, error_to_string, read, write,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/process.{unique_port}
import dream_test/unit.{describe, it}
import gleam/int.{to_string}
import gleam/result.{map_error, try}

pub fn tests() {
  describe("File helpers", [
    it("write + read roundtrip", fn() {
      // Arrange
      let path = tmp_path()

      // Setup: create the file (no assertions during setup)
      use _ <- try(write(path, "hello") |> map_error(error_to_string))

      // Act
      let actual_value = read(path)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok("hello"))
      |> require_match("expected to read back written content")
    }),

    it("delete removes a file", fn() {
      // Arrange
      let path = tmp_path()

      // Setup: create the file, then delete it (no assertions during setup)
      use _ <- try(write(path, "hello") |> map_error(error_to_string))
      use _ <- try(delete(path) |> map_error(error_to_string))

      // Act
      let actual_value = read(path)

      // Assert
      actual_value
      |> should
      |> match_equal(Error(NotFound(path)))
      |> require_match("expected deleted file to be NotFound")
    }),

    it("error_to_string formats NotFound", fn() {
      // Act
      let actual_value = error_to_string(NotFound("/x"))

      // Assert
      actual_value
      |> should
      |> match_equal("File not found: /x")
      |> require_match("expected NotFound formatting")
    }),

    it("delete_files_matching deletes files with a given extension", fn() {
      // Arrange
      let directory = "./test/tmp/file_helpers_" <> to_string(unique_port())
      let a = directory <> "/a.snap"
      let b = directory <> "/b.snap"
      let keep = directory <> "/keep.txt"

      // Setup: create 2 matching files and 1 non-matching file
      use _ <- try(write(a, "a") |> map_error(error_to_string))
      use _ <- try(write(b, "b") |> map_error(error_to_string))
      use _ <- try(write(keep, "keep") |> map_error(error_to_string))

      // Act
      let actual_value = delete_files_matching(directory, ".snap")

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(2))
      |> require_match("expected two deleted snapshots")
    }),
  ])
}

fn tmp_path() {
  "./test/tmp/file_helpers_" <> to_string(unique_port()) <> ".txt"
}
