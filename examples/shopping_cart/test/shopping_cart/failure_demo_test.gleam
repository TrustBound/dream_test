import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import shopping_cart/failure_demo.{main}

pub fn tests() {
  describe("failure_demo", [
    it("leaves the opt-in failure suite disabled", fn() {
      // Act
      let actual = main()
      // Assert
      actual
      |> should
      |> match_equal(Nil)
      |> require_match("leaves the opt-in failure suite disabled")
    }),
  ])
}
