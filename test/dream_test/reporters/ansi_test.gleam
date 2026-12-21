import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/ansi.{
  apply_if, bold, cyan, dim, green, magenta, red, yellow,
}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("dream_test/reporters/ansi", [
    it("red wraps the text in code 31", fn() {
      // Act
      let actual_value = red("text")

      // Assert
      actual_value
      |> should
      |> match_equal("\u{1b}[31mtext\u{1b}[0m")
      |> require_match("expected the red code")
    }),
    it("green wraps the text in code 32", fn() {
      // Act
      let actual_value = green("text")

      // Assert
      actual_value
      |> should
      |> match_equal("\u{1b}[32mtext\u{1b}[0m")
      |> require_match("expected the green code")
    }),
    it("yellow wraps the text in code 33", fn() {
      // Act
      let actual_value = yellow("text")

      // Assert
      actual_value
      |> should
      |> match_equal("\u{1b}[33mtext\u{1b}[0m")
      |> require_match("expected the yellow code")
    }),
    it("magenta wraps the text in code 35", fn() {
      // Act
      let actual_value = magenta("text")

      // Assert
      actual_value
      |> should
      |> match_equal("\u{1b}[35mtext\u{1b}[0m")
      |> require_match("expected the magenta code")
    }),
    it("cyan wraps the text in code 36", fn() {
      // Act
      let actual_value = cyan("text")

      // Assert
      actual_value
      |> should
      |> match_equal("\u{1b}[36mtext\u{1b}[0m")
      |> require_match("expected the cyan code")
    }),
    it("dim wraps the text in code 2", fn() {
      // Act
      let actual_value = dim("text")

      // Assert
      actual_value
      |> should
      |> match_equal("\u{1b}[2mtext\u{1b}[0m")
      |> require_match("expected the dim code")
    }),
    it("bold wraps the text in code 1", fn() {
      // Act
      let actual_value = bold("text")

      // Assert
      actual_value
      |> should
      |> match_equal("\u{1b}[1mtext\u{1b}[0m")
      |> require_match("expected the bold code")
    }),
    it("apply_if applies the style when enabled is True", fn() {
      // Act
      let actual_value = apply_if(enabled: True, style: red, text: "text")

      // Assert
      actual_value
      |> should
      |> match_equal("\u{1b}[31mtext\u{1b}[0m")
      |> require_match("expected the red code")
    }),
    it("apply_if gives the text as it is when enabled is False", fn() {
      // Act
      let actual_value = apply_if(enabled: False, style: red, text: "text")

      // Assert
      actual_value
      |> should
      |> match_equal("text")
      |> require_match("expected the text without codes")
    }),
  ])
}
