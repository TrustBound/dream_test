import dream_test/context.{value}
import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/runner.{new, run, silent}
import dream_test/suite.{type TestSuite, group, join}
import dream_test/types.{type TestResult, get_full_name, get_tests}
import dream_test/unit.{describe, it}
import dream_test/unit_context
import gleam/list.{map}

/// Each suite becomes a group inside "Shop".
pub fn grouped() -> TestSuite {
  group(name: "Shop", suites: [cart_suite(), stock_suite()])
}

/// One suite named "Shop" that holds both suites as they are.
pub fn joined() -> TestSuite {
  join(name: "Shop", suites: [cart_suite(), stock_suite()])
}

pub fn tests() {
  describe("suite.group and suite.join", [
    it("group adds the group name to each test", fn() {
      // Act
      let actual_value = full_names([grouped()])

      // Assert
      actual_value
      |> should
      |> match_equal([
        ["Shop", "Cart", "starts empty"],
        ["Shop", "Stock", "has 3 items"],
      ])
      |> require_match("expected the group name first")
    }),
    it("join keeps the names of each test", fn() {
      // Act
      let actual_value = full_names([joined()])

      // Assert
      actual_value
      |> should
      |> match_equal([["Cart", "starts empty"], ["Stock", "has 3 items"]])
      |> require_match("expected the names of the suites")
    }),
  ])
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

fn stock_suite() -> TestSuite {
  unit_context.describe("Stock", value(3), [
    unit_context.it("has 3 items", fn(items: Int) {
      // Act
      let actual_value = items

      // Assert
      actual_value
      |> should
      |> match_equal(3)
      |> require_match("the stock should have 3 items")
    }),
  ])
}

fn full_names(suites: List(TestSuite)) -> List(List(String)) {
  new(suites)
  |> silent()
  |> run()
  |> get_tests
  |> map(full_name)
}

fn full_name(result: TestResult) -> List(String) {
  get_full_name(result.groups, result.name)
}
