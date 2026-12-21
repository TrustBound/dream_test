import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/diff.{Added, NoNewlineAtEnd, Removed, Same}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import snippets/doc/reporters/diff/diff_line.{final_newline_lines}
import snippets/doc/reporters/diff/format.{final_newline_diff}
import snippets/doc/reporters/diff/lines.{one_changed_line}
import snippets/doc/reporters/diff/module.{receipt_diff}
import snippets/doc/reporters/diff/should_diff.{
  one_line_shows_as_two_lines, two_lines_show_as_a_diff,
}

pub fn tests() -> TestSuite {
  describe("Doc examples: reporters/diff", [
    it("receipt_diff gives the expected text", fn() {
      // Act
      let text = receipt_diff()

      // Assert
      text
      |> should
      |> match_equal(
        "Diff (- expected, + actual):\n    coffee 3.50\n  - croissant 2.75\n  - TOTAL 6.25\n  + croissant 2.95\n  + TOTAL 6.45\n",
      )
      |> require_match("expected receipt_diff to give the expected text")
    }),
    it("final_newline_lines gives the expected lines", fn() {
      // Act
      let result = final_newline_lines()

      // Assert
      result
      |> should
      |> match_equal([Same("a"), Removed("b"), Added("b"), NoNewlineAtEnd])
      |> require_match(
        "expected final_newline_lines to give the expected lines",
      )
    }),
    it("one_changed_line gives the expected lines", fn() {
      // Act
      let result = one_changed_line()

      // Assert
      result
      |> should
      |> match_equal([Same("a"), Removed("b"), Added("B"), Same("c")])
      |> require_match("expected one_changed_line to give the expected lines")
    }),
    it("two_lines_show_as_a_diff gives True", fn() {
      // Act
      let result = two_lines_show_as_a_diff()

      // Assert
      result
      |> should
      |> match_equal(True)
      |> require_match("expected two_lines_show_as_a_diff to give True")
    }),
    it("one_line_shows_as_two_lines gives False", fn() {
      // Act
      let result = one_line_shows_as_two_lines()

      // Assert
      result
      |> should
      |> match_equal(False)
      |> require_match("expected one_line_shows_as_two_lines to give False")
    }),
    it("final_newline_diff gives the expected text", fn() {
      // Act
      let text = final_newline_diff()

      // Assert
      text
      |> should
      |> match_equal(
        "Diff (- expected, + actual):\n    a\n  - b\n  + b\n  \\ No newline at end of text\n",
      )
      |> require_match("expected final_newline_diff to give the expected text")
    }),
  ])
}
