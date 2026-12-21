import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/reporters/ansi.{
  apply_if, bold, cyan, dim, green, magenta, red, yellow,
}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("dream_test/reporters/ansi", [
    it("red wraps the text in code 31", fn() {
      red("text")
      |> should
      |> be_equal("\u{1b}[31mtext\u{1b}[0m")
      |> or_fail_with("expected the red code")
    }),
    it("green wraps the text in code 32", fn() {
      green("text")
      |> should
      |> be_equal("\u{1b}[32mtext\u{1b}[0m")
      |> or_fail_with("expected the green code")
    }),
    it("yellow wraps the text in code 33", fn() {
      yellow("text")
      |> should
      |> be_equal("\u{1b}[33mtext\u{1b}[0m")
      |> or_fail_with("expected the yellow code")
    }),
    it("magenta wraps the text in code 35", fn() {
      magenta("text")
      |> should
      |> be_equal("\u{1b}[35mtext\u{1b}[0m")
      |> or_fail_with("expected the magenta code")
    }),
    it("cyan wraps the text in code 36", fn() {
      cyan("text")
      |> should
      |> be_equal("\u{1b}[36mtext\u{1b}[0m")
      |> or_fail_with("expected the cyan code")
    }),
    it("dim wraps the text in code 2", fn() {
      dim("text")
      |> should
      |> be_equal("\u{1b}[2mtext\u{1b}[0m")
      |> or_fail_with("expected the dim code")
    }),
    it("bold wraps the text in code 1", fn() {
      bold("text")
      |> should
      |> be_equal("\u{1b}[1mtext\u{1b}[0m")
      |> or_fail_with("expected the bold code")
    }),
    it("apply_if applies the style when enabled is True", fn() {
      apply_if(enabled: True, style: red, text: "text")
      |> should
      |> be_equal("\u{1b}[31mtext\u{1b}[0m")
      |> or_fail_with("expected the red code")
    }),
    it("apply_if gives the text as it is when enabled is False", fn() {
      apply_if(enabled: False, style: red, text: "text")
      |> should
      |> be_equal("text")
      |> or_fail_with("expected the text without codes")
    }),
  ])
}
