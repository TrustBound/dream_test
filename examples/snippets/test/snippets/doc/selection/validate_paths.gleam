import dream_test/matchers.{match_equal, require_match, should}
import dream_test/selection.{MissingArgument, validate_paths}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("validate_paths", [
    it("checks selection before running", fn() {
      // Act
      let actual = validate_paths(["--only"], [["Shop", "add"]])
      // Assert
      actual
      |> should
      |> match_equal(Error(MissingArgument))
      |> require_match("checks selection before running")
    }),
  ])
}
