import app/cart.{total}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, group, it, pending, skip, with_tags}

pub fn tests() {
  describe("Cart", [
    group("total", [
      it("is 0 for an empty cart", fn() {
        // Act
        let actual_value = total([])

        // Assert
        actual_value
        |> should
        |> match_equal(0)
        |> require_match("an empty cart should cost nothing")
      })
        |> with_tags(["smoke"]),
      it("adds the prices", fn() {
        // Act
        let actual_value = total([250, 1000, 99])

        // Assert
        actual_value
        |> should
        |> match_equal(1349)
        |> require_match("the total should be the sum of the prices")
      }),
    ]),
    group("discounts", [
      pending("takes 10% off above 100.00"),
      pending("never goes below 0"),
    ]),
    group("checkout", [
      skip("charges the card", fn() {
        // Act
        let actual_value = total([1000])

        // Assert
        actual_value
        |> should
        |> match_equal(1000)
        |> require_match("the card should be charged the total")
      }),
    ])
      |> with_tags(["integration"]),
  ])
}
