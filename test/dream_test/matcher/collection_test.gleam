import dream_test/matcher/collection.{
  contain, match_absence, match_empty, match_length,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionFailure, CollectionFailure, MatchFailed}
import dream_test/unit.{describe, it}
import gleam/option.{Some}
import matchers/prior_failure.{prior_failure}

pub fn tests() {
  describe("dream_test/matcher/collection", [
    it("contain passes when the item exists", fn() {
      // Act
      let actual_value = [1, 2, 3]

      // Assert
      actual_value
      |> should
      |> contain(2)
      |> require_match("list should contain 2")
    }),

    it("match_absence passes when the item does not exist", fn() {
      // Act
      let actual_value = [1, 2, 3]

      // Assert
      actual_value
      |> should
      |> match_absence(4)
      |> require_match("list should not contain 4")
    }),

    it("match_length passes when the length matches", fn() {
      // Act
      let actual_value = [1, 2, 3]

      // Assert
      actual_value
      |> should
      |> match_length(3)
      |> require_match("list should have length 3")
    }),

    it("match_empty passes for an empty list", fn() {
      // Act
      let actual_value = []

      // Assert
      actual_value
      |> should
      |> match_empty()
      |> require_match("empty list should be empty")
    }),

    it("contain reports the list and the missing item", fn() {
      // Act
      let actual_value = [1, 2, 3]

      // Assert
      actual_value
      |> should
      |> contain(4)
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "contain",
          message: "",
          payload: Some(CollectionFailure(
            actual: "[1, 2, 3]",
            expected: "4",
            operation: "contain",
          )),
        )),
      )
      |> require_match("contain should report the failure")
    }),

    it("contain passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> contain(1)

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("contain should keep the earlier failure")
    }),

    it("match_absence reports the list and the unwanted item", fn() {
      // Act
      let actual_value = [1, 2, 3]

      // Assert
      actual_value
      |> should
      |> match_absence(2)
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "not_contain",
          message: "",
          payload: Some(CollectionFailure(
            actual: "[1, 2, 3]",
            expected: "not 2",
            operation: "not_contain",
          )),
        )),
      )
      |> require_match("not_contain should report the failure")
    }),

    it("match_absence passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_absence(1)

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("not_contain should keep the earlier failure")
    }),

    it("match_length reports both lengths when they differ", fn() {
      // Act
      let actual_value = [1, 2, 3]

      // Assert
      actual_value
      |> should
      |> match_length(2)
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "have_length",
          message: "",
          payload: Some(CollectionFailure(
            actual: "list with length 3",
            expected: "list with length 2",
            operation: "have_length",
          )),
        )),
      )
      |> require_match("have_length should report the failure")
    }),

    it("match_length passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_length(1)

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("have_length should keep the earlier failure")
    }),

    it("match_empty reports a list that has items", fn() {
      // Act
      let actual_value = [1]

      // Assert
      actual_value
      |> should
      |> match_empty()
      |> should
      |> match_equal(
        MatchFailed(AssertionFailure(
          operator: "be_empty",
          message: "",
          payload: Some(CollectionFailure(
            actual: "[1]",
            expected: "[]",
            operation: "be_empty",
          )),
        )),
      )
      |> require_match("be_empty should report the failure")
    }),

    it("match_empty passes an earlier failure through", fn() {
      // Act
      let actual_value =
        prior_failure()
        |> match_empty()

      // Assert
      actual_value
      |> should
      |> match_equal(prior_failure())
      |> require_match("be_empty should keep the earlier failure")
    }),
  ])
}
