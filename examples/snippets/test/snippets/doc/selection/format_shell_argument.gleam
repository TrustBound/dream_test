import dream_test/matchers.{match_equal, require_match, should}
import dream_test/selection.{format_shell_argument}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("format_shell_argument", [
    it("prevents shell expansion", fn() {
      // Act
      let actual = format_shell_argument("$HOME")
      // Assert
      actual
      |> should
      |> match_equal("'$HOME'")
      |> require_match("prevents shell expansion")
    }),
  ])
}
