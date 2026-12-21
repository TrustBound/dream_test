import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{new, run}
import dream_test/types.{failed}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("types.failed", [
    it("is True after a failed test", fn() {
      // Arrange
      let report = new([failing_suite()]) |> run()

      // Act
      let actual_value =
        report
        |> failed()

      // Assert
      actual_value
      |> should
      |> match_equal(True)
      |> require_match("expected failures to be present")
    }),
  ])
}

fn failing_suite() {
  describe("failing suite", [
    it("fails", fn() {
      // Act
      let actual_value = 1

      // Assert
      actual_value
      |> should
      |> match_equal(2)
      |> require_match("intentional failure for the types.failed example")
    }),
  ])
}
