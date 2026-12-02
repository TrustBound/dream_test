import dream_test/matchers.{succeed}
import dream_test/suite.{tests}
import dream_test/types.{type AssertionResult}
import dream_test/unit.{describe, it}
import gleam/list.{map}

fn is_empty() -> Result(AssertionResult, String) {
  Ok(succeed())
}

pub fn cart_test_names() -> List(String) {
  tests(describe("Cart", [it("is empty", is_empty)]))
  |> map(fn(info) { info.name })
  // -> ["is empty"]
}
