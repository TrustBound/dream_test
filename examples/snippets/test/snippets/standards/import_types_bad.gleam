// ❌ Bad: This imports constructors, not types
import dream_test/types.{type TestResult, Passed, TestResult, Unit}

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

/// `TestResult` here is the constructor. A signature still needs
/// `types.TestResult` for the type.
pub fn example_result() -> TestResult {
  TestResult(
    name: "adds",
    groups: ["math"],
    status: Passed,
    duration_ms: 0,
    tags: [],
    failures: [],
    kind: Unit,
  )
}

pub fn tests() {
  describe("STANDARDS.md rule 7, Bad: a constructor import", [
    it("imports the constructor, not the type", fn() {
      // Act
      let result = example_result()

      // Assert
      result.name
      |> should
      |> match_equal("adds")
      |> require_match("the constructor should make the result")
    }),
  ])
}
