import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionOk}
import dream_test/unit.{describe, it}
import snippets/doc/matchers/equality/be_equal.{sum_equals_five} as _
import snippets/doc/matchers/equality/not_equal.{sum_does_not_equal_three}

pub fn tests() {
  describe("Doc examples: matchers/equality", [
    it("sum_equals_five passes", fn() {
      // Act
      let result = sum_equals_five()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected sum_equals_five to pass")
    }),
    it("sum_does_not_equal_three passes", fn() {
      // Act
      let result = sum_does_not_equal_three()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected sum_does_not_equal_three to pass")
    }),
  ])
}
