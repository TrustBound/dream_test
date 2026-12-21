import dream_test/context.{value}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit_context.{before_each, describe, it}

pub fn suite() -> TestSuite {
  describe("Counter", value(0), [
    before_each(fn(count) { Ok(count + 1) }),
    it("starts at one", fn(count: Int) {
      // Act
      let actual_value = count

      // Assert
      actual_value
      |> should
      |> match_equal(1)
      |> require_match("expected before_each to add one")
    }),
    it("starts at one again", fn(count: Int) {
      // Act
      let actual_value = count

      // Assert
      actual_value
      |> should
      |> match_equal(1)
      |> require_match("expected a new count for each test")
    }),
  ])
}
