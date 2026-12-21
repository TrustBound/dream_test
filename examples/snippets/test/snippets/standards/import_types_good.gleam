// ✅ Good: Explicit type import
import dream_test/types.{type Status, type TestResult, Passed, TestResult, Unit}

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

pub fn status_of(result: TestResult) -> Status {
  result.status
}

pub fn tests() {
  describe("STANDARDS.md rule 7, Good: an explicit type import", [
    it("uses the types in a signature", fn() {
      // Act
      let status = status_of(example_result())

      // Assert
      status
      |> should
      |> match_equal(Passed)
      |> require_match("the result should have passed")
    }),
  ])
}

fn example_result() -> TestResult {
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
