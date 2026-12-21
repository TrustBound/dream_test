import dream_test/matchers.{match_equal, require_match, should}
import dream_test/selection.{OnlyPath, validate_selected_paths}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("validate_selected_paths", [
    it("accepts a group with matching tests", fn() {
      // Act
      let actual =
        validate_selected_paths([OnlyPath("Shop", ["Shop"])], [["Shop", "add"]])
      // Assert
      actual
      |> should
      |> match_equal(Ok(Nil))
      |> require_match("accepts a group with matching tests")
    }),
  ])
}
