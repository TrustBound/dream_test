import dream_test/context.{value}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit_context.{before_all, describe, it}

pub fn suite() -> TestSuite {
  describe("Price list", value([]), [
    before_all(fn(_prices) { Ok([10, 20, 30]) }),
    it("has three prices", fn(prices: List(Int)) {
      // Act
      let actual_value = prices

      // Assert
      actual_value
      |> should
      |> match_equal([10, 20, 30])
      |> require_match("expected the prices that before_all loaded")
    }),
  ])
}
