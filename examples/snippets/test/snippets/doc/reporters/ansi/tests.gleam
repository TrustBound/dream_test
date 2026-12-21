import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import snippets/doc/reporters/ansi/apply_if.{
  plain_when_disabled, red_when_enabled,
}
import snippets/doc/reporters/ansi/bold.{bold_failures}
import snippets/doc/reporters/ansi/cyan.{cyan_feature}
import snippets/doc/reporters/ansi/dim.{dim_duration}
import snippets/doc/reporters/ansi/green.{green_percent}
import snippets/doc/reporters/ansi/magenta.{magenta_skipped}
import snippets/doc/reporters/ansi/module.{red_line_numbers}
import snippets/doc/reporters/ansi/red.{red_failed}
import snippets/doc/reporters/ansi/yellow.{yellow_percent}

pub fn tests() -> TestSuite {
  describe("Doc examples: reporters/ansi", [
    it("red_line_numbers gives the expected text", fn() {
      // Act
      let text = red_line_numbers()

      // Assert
      text
      |> should
      |> match_equal("\u{1b}[31m12-13\u{1b}[0m")
      |> require_match("expected red_line_numbers to give the expected text")
    }),
    it("red_failed gives the expected text", fn() {
      // Act
      let text = red_failed()

      // Assert
      text
      |> should
      |> match_equal("\u{1b}[31mFailed\u{1b}[0m")
      |> require_match("expected red_failed to give the expected text")
    }),
    it("green_percent gives the expected text", fn() {
      // Act
      let text = green_percent()

      // Assert
      text
      |> should
      |> match_equal("\u{1b}[32m100.0%\u{1b}[0m")
      |> require_match("expected green_percent to give the expected text")
    }),
    it("yellow_percent gives the expected text", fn() {
      // Act
      let text = yellow_percent()

      // Assert
      text
      |> should
      |> match_equal("\u{1b}[33m90.0%\u{1b}[0m")
      |> require_match("expected yellow_percent to give the expected text")
    }),
    it("magenta_skipped gives the expected text", fn() {
      // Act
      let text = magenta_skipped()

      // Assert
      text
      |> should
      |> match_equal("\u{1b}[35mSkipped\u{1b}[0m")
      |> require_match("expected magenta_skipped to give the expected text")
    }),
    it("cyan_feature gives the expected text", fn() {
      // Act
      let text = cyan_feature()

      // Assert
      text
      |> should
      |> match_equal("\u{1b}[36mFeature\u{1b}[0m")
      |> require_match("expected cyan_feature to give the expected text")
    }),
    it("dim_duration gives the expected text", fn() {
      // Act
      let text = dim_duration()

      // Assert
      text
      |> should
      |> match_equal("\u{1b}[2m12ms\u{1b}[0m")
      |> require_match("expected dim_duration to give the expected text")
    }),
    it("bold_failures gives the expected text", fn() {
      // Act
      let text = bold_failures()

      // Assert
      text
      |> should
      |> match_equal("\u{1b}[1mFailures:\u{1b}[0m")
      |> require_match("expected bold_failures to give the expected text")
    }),
    it("red_when_enabled gives the expected text", fn() {
      // Act
      let text = red_when_enabled()

      // Assert
      text
      |> should
      |> match_equal("\u{1b}[31mFailed\u{1b}[0m")
      |> require_match("expected red_when_enabled to give the expected text")
    }),
    it("plain_when_disabled gives the expected text", fn() {
      // Act
      let text = plain_when_disabled()

      // Assert
      text
      |> should
      |> match_equal("Failed")
      |> require_match("expected plain_when_disabled to give the expected text")
    }),
  ])
}
