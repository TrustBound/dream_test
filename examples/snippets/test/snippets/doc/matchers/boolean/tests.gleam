import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionOk}
import dream_test/unit.{describe, it}
import snippets/doc/matchers/boolean/be_false.{false_is_false}
import snippets/doc/matchers/boolean/be_true.{true_is_true}

pub fn tests() {
  describe("Doc examples: matchers/boolean", [
    it("true_is_true passes", fn() {
      // Act
      let result = true_is_true()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected true_is_true to pass")
    }),
    it("false_is_false passes", fn() {
      // Act
      let result = false_is_false()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected false_is_false to pass")
    }),
  ])
}
