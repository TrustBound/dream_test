import dream_test/matchers.{succeed}
import dream_test/suite.{type TestSuite, join}
import dream_test/unit.{describe, it}

pub fn checkout_suite() -> TestSuite {
  join(name: "checkout", suites: [cart_suite(), payment_suite()])
}

fn cart_suite() -> TestSuite {
  describe("Cart", [
    it("starts empty", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

fn payment_suite() -> TestSuite {
  describe("Payment", [
    it("takes a card", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}
