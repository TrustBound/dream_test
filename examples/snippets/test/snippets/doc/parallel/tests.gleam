import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type Status, type TestResult, Passed}
import dream_test/unit.{describe, it}
import gleam/list.{map}
import snippets/doc/parallel/run_tree.{run_suite_in_group}
import snippets/doc/parallel/run_tree_parallel_with_reporter.{main}

pub fn tests() -> TestSuite {
  describe("Doc examples: parallel", [
    it("run_tree_parallel_with_reporter main gives one passed result", fn() {
      // Act
      let results = main()

      // Assert
      map(results, path_and_status)
      |> should
      |> match_equal([#(["suite"], "passes", Passed)])
      |> require_match("expected one passed result in the suite group")
    }),
    it("run_suite_in_group gives one passed result inside all", fn() {
      // Act
      let result = run_suite_in_group()

      // Assert
      map(result.results, path_and_status)
      |> should
      |> match_equal([#(["all", "suite"], "passes", Passed)])
      |> require_match("expected one passed result in the all > suite groups")
    }),
  ])
}

fn path_and_status(result: TestResult) -> #(List(String), String, Status) {
  #(result.groups, result.name, result.status)
}
