//// The tests of the outputs that the guide on hooks shows.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/types.{BddFull}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import snippets/guides/hooks_check_cleanup
import snippets/guides/hooks_slow_setup.{run_with_a_short_timeout}
import snippets/hooks/setup_failure.{setup_failure_tests}
import snippets/hooks/teardown_failure.{cleanup_failure_tests}
import snippets_child_vm.{it_runs_in_child_vm}
import snippets_outputs.{
  bdd_report, child_output, expected, expected_run, render_with_bdd,
}

pub fn tests() -> TestSuite {
  describe("Guide: hooks", [
    it_runs_in_child_vm("the hooks print in their order", fn() {
      // Act
      let run = child_output("snippets/guides/hooks_order", "main")

      // Assert
      run
      |> should
      |> match_equal(expected_run(0, "guide_hooks_order"))
      |> require_match("expected test/outputs/guide_hooks_order.txt")
    }),
    it_runs_in_child_vm("the runner hooks print around the suites", fn() {
      // Act
      let run = child_output("snippets/guides/hooks_runner_hooks", "main")

      // Assert
      run
      |> should
      |> match_equal(expected_run(0, "guide_hooks_runner_hooks"))
      |> require_match("expected test/outputs/guide_hooks_runner_hooks.txt")
    }),
    it("a failing setup hook gives SetupFailed", fn() {
      // Act
      let report = bdd_report([setup_failure_tests()])

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_hooks_setup_failure"))
      |> require_match("expected test/outputs/guide_hooks_setup_failure.txt")
    }),
    it("a failing teardown hook is in its own section", fn() {
      // Act
      let report = bdd_report([cleanup_failure_tests()])

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_hooks_teardown_failure"))
      |> require_match("expected test/outputs/guide_hooks_teardown_failure.txt")
    }),
    it("a setup hook that times out gives SetupFailed", fn() {
      // Act
      let report =
        run_with_a_short_timeout()
        |> render_with_bdd(BddFull)

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_hooks_timeout"))
      |> require_match("expected test/outputs/guide_hooks_timeout.txt")
    }),
    it("the cleanup check passes", fn() {
      // Act
      let report = bdd_report([hooks_check_cleanup.tests()])

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_hooks_check"))
      |> require_match("expected test/outputs/guide_hooks_check.txt")
    }),
  ])
}
