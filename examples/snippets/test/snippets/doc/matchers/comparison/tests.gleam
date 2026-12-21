import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionOk}
import dream_test/unit.{describe, it}
import snippets/doc/matchers/comparison/be_at_least.{ten_is_at_least_ten}
import snippets/doc/matchers/comparison/be_at_most.{ten_is_at_most_ten}
import snippets/doc/matchers/comparison/be_between.{five_is_between_one_and_ten}
import snippets/doc/matchers/comparison/be_greater_than.{
  ten_is_greater_than_zero,
}
import snippets/doc/matchers/comparison/be_greater_than_float.{
  half_is_greater_than_zero,
}
import snippets/doc/matchers/comparison/be_in_range.{
  ten_is_in_range_zero_to_one_hundred,
}
import snippets/doc/matchers/comparison/be_less_than.{
  ten_is_less_than_one_hundred,
}
import snippets/doc/matchers/comparison/be_less_than_float.{
  half_is_less_than_one,
}

pub fn tests() {
  describe("Doc examples: matchers/comparison", [
    it("ten_is_greater_than_zero passes", fn() {
      // Act
      let result = ten_is_greater_than_zero()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected ten_is_greater_than_zero to pass")
    }),
    it("ten_is_less_than_one_hundred passes", fn() {
      // Act
      let result = ten_is_less_than_one_hundred()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected ten_is_less_than_one_hundred to pass")
    }),
    it("ten_is_at_least_ten passes", fn() {
      // Act
      let result = ten_is_at_least_ten()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected ten_is_at_least_ten to pass")
    }),
    it("ten_is_at_most_ten passes", fn() {
      // Act
      let result = ten_is_at_most_ten()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected ten_is_at_most_ten to pass")
    }),
    it("five_is_between_one_and_ten passes", fn() {
      // Act
      let result = five_is_between_one_and_ten()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected five_is_between_one_and_ten to pass")
    }),
    it("ten_is_in_range_zero_to_one_hundred passes", fn() {
      // Act
      let result = ten_is_in_range_zero_to_one_hundred()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected ten_is_in_range_zero_to_one_hundred to pass")
    }),
    it("half_is_greater_than_zero passes", fn() {
      // Act
      let result = half_is_greater_than_zero()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected half_is_greater_than_zero to pass")
    }),
    it("half_is_less_than_one passes", fn() {
      // Act
      let result = half_is_less_than_one()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected half_is_less_than_one to pass")
    }),
  ])
}
