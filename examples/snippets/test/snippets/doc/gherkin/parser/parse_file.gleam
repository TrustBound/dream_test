import dream_test/gherkin/parser.{parse_file}
import dream_test/gherkin/types.{type Feature}

pub fn cart_feature() -> Feature {
  let assert Ok(feature) = parse_file("test/cart.feature")
  feature
}
