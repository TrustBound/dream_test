import dream_test/matchers.{match_equal, require_match, should}
import dream_test/selection.{format_command}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("format_command", [
    it("quotes the selected path", fn() {
      // Act
      let actual = format_command(["Shop", "add item"])
      // Assert
      actual
      |> should
      |> match_equal("gleam test -- --only \"Shop/add item\"")
      |> require_match("quotes the selected path")
    }),
  ])
}
