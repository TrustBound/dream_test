import dream_test/matchers.{match_equal, require_match, should}
import dream_test/selection.{format_path}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("format_path", [
    it("escapes a slash in a name", fn() {
      // Act
      let actual = format_path(["Shop", "a/b"])
      // Assert
      actual
      |> should
      |> match_equal("Shop/a\\/b")
      |> require_match("escapes a slash in a name")
    }),
  ])
}
