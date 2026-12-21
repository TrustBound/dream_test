import dream_test/context.{value}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit_context.{describe, it}

pub fn tests() -> TestSuite {
  describe(name: "a counter", context: value(41), tests: [
    it("starts from the value of the context", fn(count: Int) {
      // Act
      let actual_value = count

      // Assert
      actual_value
      |> should
      |> match_equal(41)
      |> require_match("expected the start value 41")
    }),
  ])
}
