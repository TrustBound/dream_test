import dream_test/gherkin/feature.{InlineScenario, InlineStep}
import dream_test/gherkin/types.{And, Asterisk, But, Given, Step, Then, When} as _
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{new, run}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type Status, Passed, get_tests}
import dream_test/unit.{describe, it}
import gleam/list.{map}
import gleam/option.{None}
import snippets/doc/gherkin/feature/and.{add_more_items_step}
import snippets/doc/gherkin/feature/asterisk.{pack_passport_step}
import snippets/doc/gherkin/feature/background.{server_background}
import snippets/doc/gherkin/feature/but.{total_step}
import snippets/doc/gherkin/feature/feature as feature_example
import snippets/doc/gherkin/feature/feature_with_background
import snippets/doc/gherkin/feature/given.{empty_cart_step}
import snippets/doc/gherkin/feature/inline_step
import snippets/doc/gherkin/feature/scenario.{adding_items_scenario}
import snippets/doc/gherkin/feature/then.{cart_count_step}
import snippets/doc/gherkin/feature/when
import snippets/doc/gherkin/feature/with_tags.{smoke_scenario}

pub fn tests() {
  describe("Doc examples: gherkin/feature", [
    it("given.empty_cart_step builds a Given step", fn() {
      // Act
      let result = empty_cart_step()

      // Assert
      result
      |> should
      |> match_equal(InlineStep(keyword: Given, text: "the cart is empty"))
      |> require_match("expected empty_cart_step to give the documented result")
    }),
    it("when.add_items_step builds a When step", fn() {
      // Act
      let result = when.add_items_step()

      // Assert
      result
      |> should
      |> match_equal(InlineStep(keyword: When, text: "I add 3 items"))
      |> require_match("expected add_items_step to give the documented result")
    }),
    it("then.cart_count_step builds a Then step", fn() {
      // Act
      let result = cart_count_step()

      // Assert
      result
      |> should
      |> match_equal(InlineStep(
        keyword: Then,
        text: "the cart should have 3 items",
      ))
      |> require_match("expected cart_count_step to give the documented result")
    }),
    it("and.add_more_items_step builds a And step", fn() {
      // Act
      let result = add_more_items_step()

      // Assert
      result
      |> should
      |> match_equal(InlineStep(keyword: And, text: "I add 3 items"))
      |> require_match(
        "expected add_more_items_step to give the documented result",
      )
    }),
    it("but.total_step builds a But step", fn() {
      // Act
      let result = total_step()

      // Assert
      result
      |> should
      |> match_equal(InlineStep(
        keyword: But,
        text: "I should have 5 items total",
      ))
      |> require_match("expected total_step to give the documented result")
    }),
    it("asterisk.pack_passport_step builds a Asterisk step", fn() {
      // Act
      let result = pack_passport_step()

      // Assert
      result
      |> should
      |> match_equal(InlineStep(keyword: Asterisk, text: "I pack a passport"))
      |> require_match(
        "expected pack_passport_step to give the documented result",
      )
    }),
    it("inline_step.add_items_step builds a When step", fn() {
      // Act
      let result = inline_step.add_items_step()

      // Assert
      result
      |> should
      |> match_equal(InlineStep(keyword: When, text: "I add 3 items"))
      |> require_match("expected add_items_step to give the documented result")
    }),
    it("server_background passes", fn() {
      // Act
      let result = server_background()

      // Assert
      result
      |> should
      |> match_equal([
        Step(
          keyword: Given,
          text: "the server is running",
          doc_string: None,
          data_table: None,
          line: None,
        ),
      ])
      |> require_match(
        "expected server_background to give the documented result",
      )
    }),
    it("adding_items_scenario passes", fn() {
      // Act
      let result = adding_items_scenario()

      // Assert
      result
      |> should
      |> match_equal(
        InlineScenario(
          name: "Adding items to cart",
          steps: [
            InlineStep(keyword: Given, text: "I have 3 items in my cart"),
            InlineStep(keyword: When, text: "I add 2 more items"),
            InlineStep(keyword: Then, text: "I should have 5 items total"),
            InlineStep(keyword: But, text: "I should have 5 items total"),
          ],
          tags: [],
        ),
      )
      |> require_match(
        "expected adding_items_scenario to give the documented result",
      )
    }),
    it("smoke_scenario has the smoke tag", fn() {
      // Act
      let result = smoke_scenario().tags

      // Assert
      result
      |> should
      |> match_equal(["smoke"])
      |> require_match("expected smoke_scenario to give the documented result")
    }),
    it("feature.shopping_cart_feature runs its scenario and it passes", fn() {
      // Act
      let result = statuses(feature_example.shopping_cart_feature())

      // Assert
      result
      |> should
      |> match_equal([Passed])
      |> require_match(
        "expected shopping_cart_feature to give the documented result",
      )
    }),
    it(
      "feature_with_background.shopping_cart_feature runs both scenarios and they pass",
      fn() {
        // Act
        let result = statuses(feature_with_background.shopping_cart_feature())

        // Assert
        result
        |> should
        |> match_equal([Passed, Passed])
        |> require_match(
          "expected shopping_cart_feature to give the documented result",
        )
      },
    ),
  ])
}

fn statuses(suite: TestSuite) -> List(Status) {
  new([suite])
  |> run()
  |> get_tests
  |> map(fn(test_result) { test_result.status })
}
