import dream_test/types.{
  type TestResult, Passed, TestResult, Unit, get_full_name,
}

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

pub fn name_of(result: TestResult) -> List(String) {
  get_full_name(groups: result.groups, name: result.name)
}

pub fn tests() {
  describe("STANDARDS.md rule 7: a type and a value from one module", [
    it("gives the full name of a result", fn() {
      // Act
      let name =
        name_of(TestResult(
          name: "adds",
          groups: ["math"],
          status: Passed,
          duration_ms: 0,
          tags: [],
          failures: [],
          kind: Unit,
        ))

      // Assert
      name
      |> should
      |> match_equal(["math", "adds"])
      |> require_match("the full name should be the groups and the name")
    }),
  ])
}
