//// The tests of the outputs that the guide on large suites shows.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/types.{BddFull}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import snippets/guides/runner_failure_policy
import snippets/guides/runner_timeout.{run_with_a_short_timeout}
import snippets_child_vm.{it_runs_in_child_vm}
import snippets_outputs.{
  bdd_report, child_output, expected, expected_run, render_with_bdd,
}

pub fn tests() -> TestSuite {
  describe("Guide: large suites", [
    it_runs_in_child_vm("the CI runner prints its summary", fn() {
      // Act
      let run = child_output("snippets/guides/runner_ci_runner", "main")

      // Assert
      run
      |> should
      |> match_equal(expected_run(0, "guide_runner_ci"))
      |> require_match("expected test/outputs/guide_runner_ci.txt")
    }),
    it("a test slower than the timeout is TimedOut", fn() {
      // Act
      let report =
        run_with_a_short_timeout()
        |> render_with_bdd(BddFull)

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_runner_timeout"))
      |> require_match("expected test/outputs/guide_runner_timeout.txt")
    }),
    it("the run report check passes", fn() {
      // Act
      let report = bdd_report([runner_failure_policy.tests()])

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_runner_check"))
      |> require_match("expected test/outputs/guide_runner_check.txt")
    }),
  ])
}
