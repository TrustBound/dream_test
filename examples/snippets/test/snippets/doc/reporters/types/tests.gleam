import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe}
import snippets_child_vm.{ChildRun, it_runs_in_child_vm, run}

pub fn tests() -> TestSuite {
  describe("Doc examples: reporters/types", [
    it_runs_in_child_vm("custom main prints my report", fn() {
      // Act
      let result = run("snippets/doc/reporters/types/custom", "main")

      // Assert
      result
      |> should
      |> match_equal(
        Ok(ChildRun(status: 0, output: "My report: passed\n", error_output: "")),
      )
      |> require_match("expected the custom reporter to print its line")
    }),
  ])
}
