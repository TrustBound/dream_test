import dream_test/gherkin/discover.{find_files}
import dream_test/gherkin/steps
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{run}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type Status, AssertionOk, Passed, get_tests}
import dream_test/unit.{describe, it}
import gleam/list.{map}
import snippets/doc/gherkin/discover/features.{feature_files}
import snippets/doc/gherkin/discover/list_files.{
  list_files_finds_the_cart_feature,
}
import snippets/doc/gherkin/discover/load.{load_parses_one_feature}
import snippets/doc/gherkin/discover/module
import snippets/doc/gherkin/discover/to_suite

pub fn tests() {
  describe("Doc examples: gherkin/discover", [
    it("cart_features runs both cart scenarios and they pass", fn() {
      // Act
      let result = statuses(module.cart_features())

      // Assert
      result
      |> should
      |> match_equal([Passed, Passed])
      |> require_match("expected cart_features to give the documented result")
    }),
    it("cart_features names one test for each cart scenario", fn() {
      // Act
      let result =
        runner.new([to_suite.cart_features(steps.new(initial: Nil))])
        |> run()
        |> get_tests
        |> map(fn(test_result) { test_result.name })

      // Assert
      result
      |> should
      |> match_equal(["Adding items", "Adding multiple times"])
      |> require_match("expected cart_features to give the documented result")
    }),
    it("feature_files finds the cart feature", fn() {
      // Act
      let result = feature_files() |> find_files()

      // Assert
      result
      |> should
      |> match_equal(Ok(["test/cart.feature"]))
      |> require_match("expected feature_files to give the documented result")
    }),
    it("load_parses_one_feature passes", fn() {
      // Act
      let result = load_parses_one_feature()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected load_parses_one_feature to give the documented result",
      )
    }),
    it("list_files_finds_the_cart_feature passes", fn() {
      // Act
      let result = list_files_finds_the_cart_feature()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected list_files_finds_the_cart_feature to give the documented result",
      )
    }),
  ])
}

fn statuses(suite: TestSuite) -> List(Status) {
  runner.new([suite])
  |> run()
  |> get_tests
  |> map(fn(test_result) { test_result.status })
}
