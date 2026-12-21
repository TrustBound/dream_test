import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionOk}
import dream_test/unit.{describe, it}
import snippets/doc/file/delete.{deleted_file_is_not_found}
import snippets/doc/file/delete_files_matching.{deletes_two_snapshots}
import snippets/doc/file/error_to_string.{not_found_names_the_path}
import snippets/doc/file/read.{written_content_reads_back}
import snippets/doc/file/write.{write_a_greeting}

pub fn tests() {
  describe("Doc examples: file", [
    it("not_found_names_the_path passes", fn() {
      // Act
      let result = not_found_names_the_path()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected not_found_names_the_path to pass")
    }),
    it("written_content_reads_back passes", fn() {
      // Act
      let result = written_content_reads_back()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected written_content_reads_back to pass")
    }),
    it("write_a_greeting gives the expected value", fn() {
      // Act
      let result = write_a_greeting()

      // Assert
      result
      |> should
      |> match_equal(Ok(Nil))
      |> require_match("expected write_a_greeting to give the expected value")
    }),
    it("deleted_file_is_not_found passes", fn() {
      // Act
      let result = deleted_file_is_not_found()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected deleted_file_is_not_found to pass")
    }),
    it("deletes_two_snapshots passes", fn() {
      // Act
      let result = deletes_two_snapshots()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected deletes_two_snapshots to pass")
    }),
  ])
}
