//// The tests of the outputs that the getting started guide shows. Each
//// test runs the code of a step and compares what it prints with the
//// output file that the guide shows.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe}
import snippets_child_vm.{it_runs_in_child_vm}
import snippets_outputs.{child_output, expected_run}

pub fn tests() -> TestSuite {
  describe("Guide: getting started", [
    it_runs_in_child_vm("the first run passes and prints its report", fn() {
      // Act
      let run =
        child_output("snippets/guides/getting_started_first_test", "main")

      // Assert
      run
      |> should
      |> match_equal(expected_run(0, "guide_getting_started_first_run"))
      |> require_match(
        "expected test/outputs/guide_getting_started_first_run.txt",
      )
    }),
    it_runs_in_child_vm("a failing test gives exit status 1", fn() {
      // Act
      let run =
        child_output("snippets/guides/getting_started_failing_test", "main")

      // Assert
      run
      |> should
      |> match_equal(expected_run(1, "guide_getting_started_failing_run"))
      |> require_match(
        "expected test/outputs/guide_getting_started_failing_run.txt",
      )
    }),
    it_runs_in_child_vm("a wrong discovery pattern fails the run", fn() {
      // Act
      let run =
        child_output("snippets/guides/getting_started_wrong_pattern", "main")

      // Assert
      run
      |> should
      |> match_equal(expected_run(1, "guide_getting_started_wrong_pattern"))
      |> require_match(
        "expected test/outputs/guide_getting_started_wrong_pattern.txt",
      )
    }),
    it_runs_in_child_vm("discovery runs the runner check", fn() {
      // Act
      let run =
        child_output("snippets/guides/getting_started_discovery", "main")

      // Assert
      run
      |> should
      |> match_equal(expected_run(0, "guide_getting_started_discovery"))
      |> require_match(
        "expected test/outputs/guide_getting_started_discovery.txt",
      )
    }),
  ])
}
