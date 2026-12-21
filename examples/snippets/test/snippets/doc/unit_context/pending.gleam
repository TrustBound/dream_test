import dream_test/context.{value}
import dream_test/matchers.{succeed}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type AssertionResult}
import dream_test/unit_context.{describe, it, pending}

pub fn cart_suite() -> TestSuite {
  describe("Cart", value([]), [
    it("adds an item", adds_an_item),
    pending("removes an item"),
    pending("empties the cart"),
  ])
}

fn adds_an_item(_items: List(String)) -> Result(AssertionResult, String) {
  // Act
  let outcome = succeed()

  // Assert
  Ok(outcome)
}
