import dream_test/gherkin/step_trie.{CapturedInt, CapturedWord}
import dream_test/gherkin/steps.{StepContext, validate}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/option.{None}
import snippets/guides/gherkin_cart_steps.{add_items, cart_steps}

pub fn tests() {
  describe("The cart steps", [
    it("have no duplicate definition", fn() {
      // Act
      let problems = validate(cart_steps())

      // Assert
      problems
      |> should
      |> match_equal(Ok(Nil))
      |> require_match("each pattern should have one definition per phase")
    }),
    it("add the captured number of items", fn() {
      // Act
      let cart = add_items(3, context_with([CapturedInt(2)]))

      // Assert
      cart
      |> should
      |> match_equal(Ok(5))
      |> require_match("3 items and 2 more should be 5")
    }),
    it("fail on a capture that is not a number", fn() {
      // Act
      let cart = add_items(3, context_with([CapturedWord("two")]))

      // Assert
      cart
      |> should
      |> match_equal(Error("Capture 0 is the word \"two\", not an integer"))
      |> require_match("a word should not count as items")
    }),
  ])
}

fn context_with(captures) {
  StepContext(
    captures: captures,
    table: None,
    doc_string: None,
    scenario_id: "Shopping Cart::Adding items#1",
  )
}
