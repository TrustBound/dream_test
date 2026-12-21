import dream_test/file.{delete, error_to_string, read, write}
import dream_test/matcher/snapshot.{
  delete_snapshot, delete_snapshots_in_directory, match_snapshot,
  match_snapshot_inspect,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionFailure, MatchFailed, MatchOk, SnapshotFailure}
import dream_test/unit.{describe, it}
import gleam/dynamic.{type Dynamic}
import gleam/option.{Some}
import gleam/result
import matchers/failure_operator.{have_failure_operator}
import matchers/prior_failure.{prior_failure}

pub fn tests() {
  describe("dream_test/matcher/snapshot", [
    it("match_snapshot creates a snapshot when missing", fn() {
      // Arrange
      let path = "./test/tmp/snapshots/match_snapshot_create.snap"

      // Act
      let _ = delete_snapshot(path)

      // Assert
      "hello"
      |> should
      |> match_snapshot(path)
      |> require_match("should create snapshot on first run")
    }),

    it("match_snapshot matches an existing snapshot", fn() {
      // Arrange
      let path = "./test/tmp/snapshots/match_snapshot_existing.snap"
      let _ = delete_snapshot(path)

      // Act
      let _ = write(path, "hello")

      // Assert
      "hello"
      |> should
      |> match_snapshot(path)
      |> require_match("should match existing snapshot")
    }),

    it("match_snapshot fails when content differs", fn() {
      // Arrange
      let path = "./test/tmp/snapshots/match_snapshot_mismatch.snap"
      let _ = delete_snapshot(path)

      // Act
      let _ = write(path, "expected")

      // Assert
      "actual"
      |> should
      |> match_snapshot(path)
      |> have_failure_operator("match_snapshot")
      |> require_match("expected mismatch to fail with operator match_snapshot")
    }),

    it("delete_snapshot is idempotent", fn() {
      // Arrange
      let path = "./test/tmp/snapshots/clear_snapshot_idempotent.snap"
      let _ = delete_snapshot(path)

      // Act
      let actual_value = delete_snapshot(path)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(Nil))
      |> require_match("clear_snapshot should succeed even when missing")
    }),

    it(
      "delete_snapshots_in_directory deletes .snap files and keeps other files",
      fn() {
        // Arrange
        let dir = "./test/tmp/snapshots/clear_dir"
        let _ = write(dir <> "/a.snap", "a")
        let _ = write(dir <> "/b.snap", "b")
        let _ = write(dir <> "/c.txt", "c")

        let _ = delete_snapshots_in_directory(dir)

        // Act
        let actual_value = read(dir <> "/c.txt")

        // Assert
        actual_value
        |> should
        |> match_equal(Ok("c"))
        |> require_match("non-.snap file should remain")
      },
    ),

    it("match_snapshot ignores a CRLF line end at the end of the file", fn() {
      // Arrange
      let path = "./test/tmp/snapshots/match_snapshot_crlf.snap"

      // Act
      let _ = write(path, "hello\r\n")

      // Assert
      "hello"
      |> should
      |> match_snapshot(path)
      |> require_match("a trailing CRLF should not cause a mismatch")
    }),

    it("match_snapshot ignores a LF line end at the end of the file", fn() {
      // Arrange
      let path = "./test/tmp/snapshots/match_snapshot_lf.snap"

      // Act
      let _ = write(path, "hello\n")

      // Assert
      "hello"
      |> should
      |> match_snapshot(path)
      |> require_match("a trailing LF should not cause a mismatch")
    }),

    it("match_snapshot ignores a CR at the end of the file", fn() {
      // Arrange
      let path = "./test/tmp/snapshots/match_snapshot_cr.snap"

      // Act
      let _ = write(path, "hello\r")

      // Assert
      "hello"
      |> should
      |> match_snapshot(path)
      |> require_match("a trailing CR should not cause a mismatch")
    }),

    it("match_snapshot reports both texts on a mismatch", fn() {
      // Arrange
      let path = "./test/tmp/snapshots/match_snapshot_mismatch_payload.snap"

      // Act
      let _ = write(path, "expected")

      // Assert
      "actual"
      |> should
      |> match_snapshot(path)
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "match_snapshot",
          message: "",
          payload: Some(SnapshotFailure(
            actual: "actual",
            expected: "expected",
            snapshot_path: path,
            is_missing: False,
          )),
        )),
      )
      |> require_match("match_snapshot should report the mismatch")
    }),

    it(
      "match_snapshot reports the texts it compared, with no final newline",
      fn() {
        // Arrange
        let path = "./test/tmp/snapshots/match_snapshot_compared_texts.snap"
        let _ = write(path, "a\nb\n")

        // Act
        let result =
          "a\nc\n"
          |> should
          |> match_snapshot(path)

        // Assert
        result
        |> should
        |> match_equal(
          MatchFailed(AssertionFailure(
            operator: "match_snapshot",
            message: "",
            payload: Some(SnapshotFailure(
              actual: "a\nc",
              expected: "a\nb",
              snapshot_path: path,
              is_missing: False,
            )),
          )),
        )
        |> require_match("the payload should hold the compared texts")
      },
    ),

    it("match_snapshot reports a snapshot path it cannot read", fn() {
      // Arrange
      let path = "./test/tmp/snapshots/match_snapshot_directory.snap"

      // Act
      let _ = write(path <> "/inner.txt", "")

      // Assert
      "hello"
      |> should
      |> match_snapshot(path)
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "match_snapshot",
          message: "Failed to read snapshot: Is a directory: " <> path,
          payload: Some(SnapshotFailure(
            actual: "",
            expected: "",
            snapshot_path: path,
            is_missing: True,
          )),
        )),
      )
      |> require_match("match_snapshot should report the read error")
    }),

    it("match_snapshot reports a new snapshot it cannot write", fn() {
      // Arrange
      let path = "./test/tmp/snapshots/match_snapshot_dangling.snap"

      // Act
      let result =
        with_dangling_link(path, fn() {
          "hello"
          |> should
          |> match_snapshot(path)
        })

      // Assert
      result
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "match_snapshot",
          message: "Failed to write snapshot: File not found: " <> path,
          payload: Some(SnapshotFailure(
            actual: "",
            expected: "",
            snapshot_path: path,
            is_missing: True,
          )),
        )),
      )
      |> require_match("match_snapshot should report the write error")
    }),

    it("match_snapshot passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_snapshot("./test/tmp/snapshots/never_written.snap")

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("match_snapshot should keep the earlier failure")
    }),

    it("match_snapshot_inspect writes the inspected value when missing", fn() {
      // Arrange
      let path = "./test/tmp/snapshots/match_snapshot_inspect_create.snap"
      let _ = delete_snapshot(path)
      let _ = [1, 2] |> should |> match_snapshot_inspect(path)

      // Act
      let actual_value = read(path)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok("[1, 2]"))
      |> require_match(
        "match_snapshot_inspect should write the inspected value",
      )
    }),

    it("match_snapshot_inspect matches an existing snapshot", fn() {
      // Arrange
      let path = "./test/tmp/snapshots/match_snapshot_inspect_existing.snap"

      // Act
      let _ = write(path, "[1, 2]\n")

      // Assert
      [1, 2]
      |> should
      |> match_snapshot_inspect(path)
      |> should
      |> match_equal(MatchOk([1, 2]))
      |> require_match("match_snapshot_inspect should match and keep the value")
    }),

    it("match_snapshot_inspect reports both texts on a mismatch", fn() {
      // Arrange
      let path = "./test/tmp/snapshots/match_snapshot_inspect_mismatch.snap"

      // Act
      let _ = write(path, "[1, 2]")

      // Assert
      [3]
      |> should
      |> match_snapshot_inspect(path)
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "match_snapshot_inspect",
          message: "",
          payload: Some(SnapshotFailure(
            actual: "[3]",
            expected: "[1, 2]",
            snapshot_path: path,
            is_missing: False,
          )),
        )),
      )
      |> require_match("match_snapshot_inspect should report the mismatch")
    }),

    it("match_snapshot_inspect reports a snapshot path it cannot read", fn() {
      // Arrange
      let path = "./test/tmp/snapshots/match_snapshot_inspect_directory.snap"

      // Act
      let _ = write(path <> "/inner.txt", "")

      // Assert
      [1]
      |> should
      |> match_snapshot_inspect(path)
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "match_snapshot_inspect",
          message: "Failed to read snapshot: Is a directory: " <> path,
          payload: Some(SnapshotFailure(
            actual: "",
            expected: "",
            snapshot_path: path,
            is_missing: True,
          )),
        )),
      )
      |> require_match("match_snapshot_inspect should report the read error")
    }),

    it("match_snapshot_inspect reports a new snapshot it cannot write", fn() {
      // Arrange
      let path = "./test/tmp/snapshots/match_snapshot_inspect_dangling.snap"

      // Act
      let result =
        with_dangling_link(path, fn() {
          [1]
          |> should
          |> match_snapshot_inspect(path)
        })

      // Assert
      result
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "match_snapshot_inspect",
          message: "Failed to write snapshot: File not found: " <> path,
          payload: Some(SnapshotFailure(
            actual: "",
            expected: "",
            snapshot_path: path,
            is_missing: True,
          )),
        )),
      )
      |> require_match("match_snapshot_inspect should report the write error")
    }),

    it("match_snapshot_inspect passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_snapshot_inspect("./test/tmp/snapshots/never_written.snap")

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("match_snapshot_inspect should keep the earlier failure")
    }),

    it("delete_snapshot reports a path it cannot delete", fn() {
      // Arrange
      let parent = "./test/tmp/snapshots/clear_snapshot_parent_file"
      let _ = write(parent, "a file, not a directory")
      let path = parent <> "/x.snap"

      // Act
      let actual_value = delete_snapshot(path)

      // Assert
      actual_value
      |> result.map_error(error_to_string)
      |> should
      |> match_equal(Error("File error (enotdir): " <> path))
      |> require_match("clear_snapshot should report the delete error")
    }),

    it("delete_snapshots_in_directory reports a directory it cannot list", fn() {
      // Arrange
      let path = "./test/tmp/snapshots/clear_directory_is_a_file"
      let _ = write(path, "a file, not a directory")

      // Act
      let actual_value = delete_snapshots_in_directory(path)

      // Assert
      actual_value
      |> result.map_error(error_to_string)
      |> should
      |> match_equal(Error("File error (enotdir): " <> path))
      |> require_match("clear_snapshots_in_directory should report the error")
    }),
  ])
}

/// Run `body` while `path` is a symbolic link to a file in a directory that
/// does not exist, then delete the link.
///
/// Reading the link gives "not found", and writing through it fails too.
/// The link must not stay: a dangling link stops Gleam from copying this
/// project as a path dependency (examples/snippets).
fn with_dangling_link(path: String, body: fn() -> a) -> a {
  let _ = delete(path)
  let _ = write(path <> ".keep", "")
  let _ = make_symlink("missing_directory/target.snap", path)
  let result = body()
  let _ = delete(path)
  result
}

@external(erlang, "file", "make_symlink")
fn make_symlink(target: String, link: String) -> Dynamic
