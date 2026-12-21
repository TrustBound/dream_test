import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/option.{None}
import snippets/doc/coverage/format/escape_markup.{escaped_comparison}
import snippets/doc/coverage/format/excluded_file.{generated_file_text}
import snippets/doc/coverage/format/excluded_summary.{nothing_was_excluded}
import snippets/doc/coverage/format/file_count.{two_files}
import snippets/doc/coverage/format/ignored_range.{debug_only_range_text}
import snippets/doc/coverage/format/line_counts.{eighteen_of_twenty}
import snippets/doc/coverage/format/line_range.{lines_twelve_to_thirteen}
import snippets/doc/coverage/format/missed_lines.{missed_lines_of_file}
import snippets/doc/coverage/format/module.{ninety_percent}
import snippets/doc/coverage/format/module_import_style.{all_lines_ran}
import snippets/doc/coverage/format/percent.{percent_rounds_down}

pub fn tests() {
  describe("Doc examples: coverage/format", [
    it("ninety_percent gives the documented result", fn() {
      // Act
      let result = ninety_percent()

      // Assert
      result
      |> should
      |> match_equal("90.0%")
      |> require_match("expected ninety_percent to give the documented result")
    }),
    it("all_lines_ran gives the documented result", fn() {
      // Act
      let result = all_lines_ran()

      // Assert
      result
      |> should
      |> match_equal("100.0%")
      |> require_match("expected all_lines_ran to give the documented result")
    }),
    it("percent_rounds_down gives the documented result", fn() {
      // Act
      let result = percent_rounds_down()

      // Assert
      result
      |> should
      |> match_equal("96.6%")
      |> require_match(
        "expected percent_rounds_down to give the documented result",
      )
    }),
    it("eighteen_of_twenty gives the documented result", fn() {
      // Act
      let result = eighteen_of_twenty()

      // Assert
      result
      |> should
      |> match_equal("18/20")
      |> require_match(
        "expected eighteen_of_twenty to give the documented result",
      )
    }),
    it("lines_twelve_to_thirteen gives the documented result", fn() {
      // Act
      let result = lines_twelve_to_thirteen()

      // Assert
      result
      |> should
      |> match_equal("12-13")
      |> require_match(
        "expected lines_twelve_to_thirteen to give the documented result",
      )
    }),
    it("missed_lines_of_file gives the documented result", fn() {
      // Act
      let result = missed_lines_of_file()

      // Assert
      result
      |> should
      |> match_equal(["12-13", "20"])
      |> require_match(
        "expected missed_lines_of_file to give the documented result",
      )
    }),
    it("debug_only_range_text gives the documented result", fn() {
      // Act
      let result = debug_only_range_text()

      // Assert
      result
      |> should
      |> match_equal("40-44 (debug only)")
      |> require_match(
        "expected debug_only_range_text to give the documented result",
      )
    }),
    it("generated_file_text gives the documented result", fn() {
      // Act
      let result = generated_file_text()

      // Assert
      result
      |> should
      |> match_equal("excluded: matches src/app/generated/** (generated code)")
      |> require_match(
        "expected generated_file_text to give the documented result",
      )
    }),
    it("nothing_was_excluded gives the documented result", fn() {
      // Act
      let result = nothing_was_excluded()

      // Assert
      result
      |> should
      |> match_equal(None)
      |> require_match(
        "expected nothing_was_excluded to give the documented result",
      )
    }),
    it("two_files gives the documented result", fn() {
      // Act
      let result = two_files()

      // Assert
      result
      |> should
      |> match_equal("2 files")
      |> require_match("expected two_files to give the documented result")
    }),
    it("escaped_comparison gives the documented result", fn() {
      // Act
      let result = escaped_comparison()

      // Assert
      result
      |> should
      |> match_equal("a &lt; b &amp;&amp; c")
      |> require_match(
        "expected escaped_comparison to give the documented result",
      )
    }),
  ])
}
