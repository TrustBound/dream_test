import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionOk}
import dream_test/unit.{describe, it}
import snippets/doc/matchers/option/be_none.{none_is_empty}
import snippets/doc/matchers/option/be_some.{some_holds_forty_two}

pub fn tests() {
  describe("Doc examples: matchers/option", [
    it("some_holds_forty_two passes", fn() {
      // Act
      let result = some_holds_forty_two()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected some_holds_forty_two to pass")
    }),
    it("none_is_empty passes", fn() {
      // Act
      let result = none_is_empty()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected none_is_empty to pass")
    }),
  ])
}
