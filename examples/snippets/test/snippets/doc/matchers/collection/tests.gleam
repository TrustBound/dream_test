import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionOk}
import dream_test/unit.{describe, it}
import snippets/doc/matchers/collection/be_empty.{list_is_empty}
import snippets/doc/matchers/collection/contain.{list_contains_two}
import snippets/doc/matchers/collection/have_length.{list_has_three_items}
import snippets/doc/matchers/collection/not_contain.{list_does_not_contain_d}

pub fn tests() {
  describe("Doc examples: matchers/collection", [
    it("list_contains_two passes", fn() {
      // Act
      let result = list_contains_two()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected list_contains_two to pass")
    }),
    it("list_does_not_contain_d passes", fn() {
      // Act
      let result = list_does_not_contain_d()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected list_does_not_contain_d to pass")
    }),
    it("list_has_three_items passes", fn() {
      // Act
      let result = list_has_three_items()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected list_has_three_items to pass")
    }),
    it("list_is_empty passes", fn() {
      // Act
      let result = list_is_empty()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected list_is_empty to pass")
    }),
  ])
}
