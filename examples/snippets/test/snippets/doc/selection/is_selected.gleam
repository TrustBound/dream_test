import dream_test/matchers.{match_equal, require_match, should}
import dream_test/selection.{OnlyPath, is_selected}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("is_selected", [
    it("selects children of a group", fn() {
      // Act
      let actual =
        is_selected([OnlyPath("Shop", ["Shop"])], ["Shop", "add item"])
      // Assert
      actual
      |> should
      |> match_equal(True)
      |> require_match("selects children of a group")
    }),
  ])
}
