import dream_test/matchers.{succeed}
import dream_test/suite.{type TestSuite, with_source}
import dream_test/unit.{describe, it}

pub fn tests() -> TestSuite {
  describe("Cart", [it("is empty", fn() { Ok(succeed()) })])
}

pub fn cart_suite_with_source() -> TestSuite {
  with_source(suite: tests(), source: "cart_test")
}
