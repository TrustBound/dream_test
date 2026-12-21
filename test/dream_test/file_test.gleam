import dream_test/child_timeout.{with_child_timeout}
import dream_test/file.{
  type FileError, FileSystemError, IsDirectory, NoSpace, NotFound,
  PermissionDenied, delete, delete_files_matching, error_to_string, read, write,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("dream_test/file", [
    it("write succeeds", fn() {
      // Arrange
      let path = "./test/tmp/file_api_test/write_" <> unique_name() <> ".txt"

      // Act
      let actual_value = write(path, "hello")

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(Nil))
      |> require_match("expected write to succeed")
    }),

    it("read returns written content", fn() {
      // Arrange
      let path = "./test/tmp/file_api_test/read_" <> unique_name() <> ".txt"
      let _ = write(path, "hello")

      // Act
      let actual_value = read(path)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok("hello"))
      |> require_match("expected read to return written content")
    }),

    it("delete succeeds", fn() {
      // Arrange
      let path = "./test/tmp/file_api_test/delete_" <> unique_name() <> ".txt"
      let _ = write(path, "hello")

      // Act
      let actual_value = delete(path)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(Nil))
      |> require_match("expected delete to succeed")
    }),

    it("delete is idempotent", fn() {
      // Arrange
      let path =
        "./test/tmp/file_api_test/delete_idempotent_" <> unique_name() <> ".txt"
      let _ = delete(path)

      // Act
      let actual_value = delete(path)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(Nil))
      |> require_match("expected delete to be idempotent")
    }),

    it("delete_files_matching returns count of deleted files", fn() {
      // Arrange
      let dir =
        "./test/tmp/file_api_test/delete_files_matching_" <> unique_name()
      let a = dir <> "/a.tmp"
      let b = dir <> "/b.tmp"
      let c = dir <> "/c.other"
      let _ = write(a, "a")
      let _ = write(b, "b")
      let _ = write(c, "c")

      // Act
      let actual_value = delete_files_matching(dir, ".tmp")

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(2))
      |> require_match("expected 2 tmp files deleted")
    }),

    it("delete_files_matching deletes matching files", fn() {
      // Arrange
      let dir =
        "./test/tmp/file_api_test/delete_files_matching_deleted_"
        <> unique_name()
      let a = dir <> "/a.tmp"
      let _ = write(a, "a")
      let _ = delete_files_matching(dir, ".tmp")

      // Act
      let actual_value = read(a)

      // Assert
      actual_value
      |> should
      |> match_equal(Error(NotFound(a)))
      |> require_match("a.tmp should be deleted")
    }),

    it("delete_files_matching keeps non-matching files", fn() {
      // Arrange
      let dir =
        "./test/tmp/file_api_test/delete_files_matching_keep_" <> unique_name()
      let c = dir <> "/c.other"
      let _ = write(c, "c")
      let _ = delete_files_matching(dir, ".tmp")

      // Act
      let actual_value = read(c)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok("c"))
      |> require_match("c.other should remain")
    }),

    it("delete_files_matching reads a brace in the directory as text", fn() {
      // Arrange
      let dir = "./test/tmp/file_api_test/brace{" <> unique_name()
      let _ = write(dir <> "/a.tmp", "a")
      let _ = write(dir <> "/b.tmp", "b")

      // Act
      let actual_value = delete_files_matching(dir, ".tmp")

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(2))
      |> require_match("expected 2 tmp files deleted in the brace directory")
    }),

    it("delete_files_matching leaves a directory that a star would match", fn() {
      // Arrange
      let id = unique_name()
      let star_dir = "./test/tmp/file_api_test/star_" <> id <> "*"
      let sibling = "./test/tmp/file_api_test/star_" <> id <> "x/a.tmp"
      let _ = write(star_dir <> "/a.tmp", "a")
      let _ = write(sibling, "sibling")
      let _ = delete_files_matching(star_dir, ".tmp")

      // Act
      let actual_value = read(sibling)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok("sibling"))
      |> require_match("the sibling directory's file should remain")
    }),

    it("delete_files_matching gives 0 for a missing directory", fn() {
      // Arrange
      let dir = "./test/tmp/file_api_test/missing_" <> unique_name()

      // Act
      let actual_value = delete_files_matching(dir, ".tmp")

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(0))
      |> require_match("expected no files deleted in a missing directory")
    }),

    it("delete_files_matching reports a path that is a file", fn() {
      // Arrange
      let path =
        "./test/tmp/file_api_test/not_a_dir_" <> unique_name() <> ".txt"
      let _ = write(path, "x")

      // Act
      let actual_value = delete_files_matching(path, ".tmp")

      // Assert
      actual_value
      |> should
      |> match_equal(Error(FileSystemError(path, "enotdir")))
      |> require_match("expected enotdir for a file path")
    }),

    it("delete_files_matching skips a matching name it cannot delete", fn() {
      // Arrange
      let dir = "./test/tmp/file_api_test/skip_" <> unique_name()
      let _ = write(dir <> "/a.tmp", "a")
      let _ = write(dir <> "/sub.tmp/inner.txt", "a directory named sub.tmp")

      // Act
      let actual_value = delete_files_matching(dir, ".tmp")

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(1))
      |> require_match(
        "only a.tmp should be deleted, not the sub.tmp directory",
      )
    }),

    it("write gives NoSpace for a file on a full disk", fn() {
      // Act
      let #(path, result) = with_file_on_full_disk(write_hello)

      // Assert
      result
      |> should
      |> match_equal(Error(NoSpace(path)))
      |> require_match("expected NoSpace for the file on the full disk")
    })
      |> with_child_timeout,

    it("error_to_string formats NotFound", fn() {
      // Act
      let actual_value = error_to_string(NotFound("/x"))

      // Assert
      actual_value
      |> should
      |> match_equal("File not found: /x")
      |> require_match("NotFound formatting")
    }),

    it("error_to_string formats PermissionDenied", fn() {
      // Act
      let actual_value = error_to_string(PermissionDenied("/x"))

      // Assert
      actual_value
      |> should
      |> match_equal("Permission denied: /x")
      |> require_match("PermissionDenied formatting")
    }),

    it("error_to_string formats IsDirectory", fn() {
      // Act
      let actual_value = error_to_string(IsDirectory("/x"))

      // Assert
      actual_value
      |> should
      |> match_equal("Is a directory: /x")
      |> require_match("IsDirectory formatting")
    }),

    it("error_to_string formats NoSpace", fn() {
      // Act
      let actual_value = error_to_string(NoSpace("/x"))

      // Assert
      actual_value
      |> should
      |> match_equal("No space left on device: /x")
      |> require_match("NoSpace formatting")
    }),

    it("error_to_string formats FileSystemError", fn() {
      // Act
      let actual_value = error_to_string(FileSystemError("/x", "enoent"))

      // Assert
      actual_value
      |> should
      |> match_equal("File error (enoent): /x")
      |> require_match("FileSystemError formatting")
    }),
  ])
}

/// A name that no other call gives, in this run or an earlier run that left
/// files in `test/tmp`.
@external(erlang, "dream_test_coverage_test_ffi", "unique_name")
fn unique_name() -> String

fn write_hello(path: String) -> Result(Nil, FileError) {
  write(path, "hello")
}

/// Call `run` with the path of a new file on a real device that has no
/// free space, and give the path and the result. Fails the test on a
/// system that has no such device.
@external(erlang, "dream_test_file_test_ffi", "with_file_on_full_disk")
fn with_file_on_full_disk(run: fn(String) -> a) -> #(String, a)
