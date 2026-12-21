import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionOk}
import dream_test/unit.{describe, it}
import snippets/doc/matchers/fail_with.{one_plus_one_is_two}

pub fn tests() {
  describe("Doc examples: matchers", [
    it("one_plus_one_is_two passes", fn() {
      // Act
      let result = one_plus_one_is_two()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected one_plus_one_is_two to pass")
    }),
  ])
}
