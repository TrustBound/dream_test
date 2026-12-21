import app/generated/db.{table_name}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("generated/db", [
    it("returns the reference table name", fn() {
      // Act
      let actual = table_name()
      // Assert
      actual
      |> should
      |> match_equal("carts")
      |> require_match("returns the reference table name")
    }),
  ])
}
