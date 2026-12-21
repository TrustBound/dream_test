import dream_test/matchers.{succeed}
import dream_test/suite.{type TestSuite, set_source}
import dream_test/unit.{describe, it}

pub fn tests() -> TestSuite {
  describe("Cart", [
    it("is empty", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn cart_suite_with_source() -> TestSuite {
  set_source(suite: tests(), source: "cart_test")
}
