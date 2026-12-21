import dream_test/file.{delete, error_to_string, read, write}
import dream_test/matchers.{match_equal, match_ok, require_match, should}
import dream_test/unit.{after_all, before_all, describe, it}
import gleam/result.{map, map_error}
import gleam/string.{uppercase}

/// The file that the hooks make and remove.
pub const alice_file = "build/guide_hooks/alice.txt"

pub fn tests() {
  describe("User files", [
    before_all(write_alice),
    after_all(delete_alice),
    it("reads a user", fn() {
      // Act
      let actual_value = read(alice_file)

      // Assert
      actual_value
      |> should
      |> match_ok()
      |> match_equal("Alice")
      |> require_match("the file should hold Alice")
    }),
    it("reads the name in capitals", fn() {
      // Act
      let actual_value =
        read(alice_file)
        |> map(uppercase)

      // Assert
      actual_value
      |> should
      |> match_ok()
      |> match_equal("ALICE")
      |> require_match("the name should be ALICE in capitals")
    }),
  ])
}

fn write_alice() -> Result(Nil, String) {
  write(alice_file, "Alice")
  |> map_error(error_to_string)
}

fn delete_alice() -> Result(Nil, String) {
  delete(alice_file)
  |> map_error(error_to_string)
}
