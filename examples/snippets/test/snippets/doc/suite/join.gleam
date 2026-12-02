import dream_test/matchers.{succeed}
import dream_test/suite.{type TestSuite, join}
import dream_test/unit.{describe, it}

fn cart_suite() -> TestSuite {
  describe("Cart", [it("starts empty", fn() { Ok(succeed()) })])
}

fn payment_suite() -> TestSuite {
  describe("Payment", [it("takes a card", fn() { Ok(succeed()) })])
}

pub fn checkout_suite() -> TestSuite {
  join(name: "checkout", suites: [cart_suite(), payment_suite()])
}
