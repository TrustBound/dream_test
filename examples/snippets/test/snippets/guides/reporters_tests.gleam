//// The tests of the outputs that the guide on reporters shows.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/types.{BddFailuresOnly, BddFull, BddSummaryOnly} as _
import dream_test/runner.{new, silent}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}
import gleam/result.{map}
import snippets/guides/reporters_annotation_tests
import snippets/guides/reporters_shop.{shop_tests}
import snippets_child_vm.{
  type ChildRun, it_runs_in_child_vm, without_progress_and_durations,
}
import snippets_outputs.{
  bdd_report, child_output, expected, expected_run, render_with_bdd, stable_json,
}

pub fn tests() -> TestSuite {
  describe("Guide: reporters", [
    it("the full report", fn() {
      // Act
      let text = render_with_bdd(shop_report(), BddFull)

      // Assert
      Ok(text)
      |> should
      |> match_equal(expected("guide_reporters_full"))
      |> require_match("expected test/outputs/guide_reporters_full.txt")
    }),
    it("the failures only report", fn() {
      // Act
      let text = render_with_bdd(shop_report(), BddFailuresOnly)

      // Assert
      Ok(text)
      |> should
      |> match_equal(expected("guide_reporters_failures_only"))
      |> require_match(
        "expected test/outputs/guide_reporters_failures_only.txt",
      )
    }),
    it("the summary only report", fn() {
      // Act
      let text = render_with_bdd(shop_report(), BddSummaryOnly)

      // Assert
      Ok(text)
      |> should
      |> match_equal(expected("guide_reporters_summary_only"))
      |> require_match("expected test/outputs/guide_reporters_summary_only.txt")
    }),
    it("the JSON report", fn() {
      // Act
      let text = stable_json(shop_report())

      // Assert
      Ok(text)
      |> should
      |> match_equal(expected("guide_reporters_json"))
      |> require_match("expected test/outputs/guide_reporters_json.txt")
    }),
    it_runs_in_child_vm("the CI run prints its reports", fn() {
      // Act
      let run = child_output("snippets/guides/reporters_ci", "main")

      // Assert
      run
      |> should
      |> match_equal(expected_run(1, "guide_reporters_ci"))
      |> require_match("expected test/outputs/guide_reporters_ci.txt")
    }),
    it_runs_in_child_vm("a crashing reporter writes an error", fn() {
      // Act
      let run = crash_run()

      // Assert
      run
      |> should
      |> match_equal(
        expected("guide_reporters_crash")
        |> map(crash_run_with_error_output),
      )
      |> require_match("expected test/outputs/guide_reporters_crash.txt")
    }),
    it("the annotation tests pass", fn() {
      // Act
      let report = bdd_report([reporters_annotation_tests.tests()])

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_reporters_check"))
      |> require_match("expected test/outputs/guide_reporters_check.txt")
    }),
  ])
}

/// The exit status, the output and the error output of the run with a
/// crashing reporter.
pub fn crash_run() -> Result(#(Int, String, String), String) {
  snippets_child_vm.run("snippets/guides/reporters_crash", "main")
  |> map(stable_crash_run)
}

fn shop_report() -> RunReport {
  new([shop_tests()])
  |> silent()
  |> runner.run()
}

fn stable_crash_run(run: ChildRun) -> #(Int, String, String) {
  #(run.status, without_progress_and_durations(run.output), run.error_output)
}

fn crash_run_with_error_output(error_output: String) -> #(Int, String, String) {
  #(1, "Summary: 1 run, 0 failed, 1 passed in <duration>\n", error_output)
}
