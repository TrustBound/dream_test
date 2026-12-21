//// A checkout suite with one test of each status but one, for the reports
//// that the guide on reporters shows. The suite is `shop_tests`, so test
//// discovery runs only `tests`, which checks the statuses.

import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/reporters/summary.{count}
import dream_test/runner.{new, run, silent}
import dream_test/unit.{describe, group, it, pending, skip, with_tags}

pub fn shop_tests() {
  describe("Checkout", [
    it("totals the cart", fn() {
      // Act
      let actual_value = 1000 + 250

      // Assert
      actual_value
      |> should
      |> match_equal(1250)
      |> require_match("the total should be 1250")
    })
      |> with_tags(["smoke"]),
    it("adds the tax", fn() {
      // Act
      let actual_value = 1250 * 120 / 100

      // Assert
      actual_value
      |> should
      |> match_equal(1525)
      |> require_match("20% tax on 1250 should be 1525")
    }),
    group("payment", [
      skip("charges the card", fn() {
        // Act
        let outcome = succeed()

        // Assert
        Ok(outcome)
      }),
      pending("refunds a cancelled order"),
    ]),
  ])
}

pub fn tests() {
  describe("The checkout suite", [
    it("has one failing test", fn() {
      // Act
      let report =
        new([shop_tests()])
        |> silent()
        |> run()

      // Assert
      count(report).failed
      |> should
      |> match_equal(1)
      |> require_match("only the tax test should fail")
    }),
  ])
}
