import dream_test/context.{value}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type AssertionResult}
import dream_test/unit_context.{describe, it}

pub fn cart_suite() -> TestSuite {
  describe("Cart", value([]), [it("starts empty", assert_empty)])
}

fn assert_empty(items: List(String)) -> Result(AssertionResult, String) {
  // Act
  let actual_value = items

  // Assert
  actual_value
  |> should
  |> match_equal([])
  |> require_match("expected an empty cart")
}
