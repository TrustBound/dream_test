import dream_test/matchers.{match_equal, require_match, should}
import dream_test/selection.{OnlyPath, parse_arguments}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("parse_arguments", [
    it("ignores options from the host", fn() {
      // Act
      let actual = parse_arguments(["--verbose", "--only", "Shop/add"])
      // Assert
      actual
      |> should
      |> match_equal(Ok([OnlyPath("Shop/add", ["Shop", "add"])]))
      |> require_match("ignores options from the host")
    }),
  ])
}
