import dream_test/suite.{name}
import dream_test/unit.{describe}

pub fn cart_name() -> String {
  name(describe("Cart", []))
  // -> "Cart"
}
