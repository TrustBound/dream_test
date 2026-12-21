import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import shopping_cart/products.{apple, banana, bread, milk, orange}

pub fn tests() {
  describe("products", [
    it("keeps catalog identifiers stable", fn() {
      // Act
      let actual = [apple().id, banana().id, orange().id, milk().id, bread().id]
      // Assert
      actual
      |> should
      |> match_equal(["apple", "banana", "orange", "milk", "bread"])
      |> require_match("keeps catalog identifiers stable")
    }),
  ])
}
