import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/parallel.{
  RunTreeParallelWithReporterConfig, RunTreeParallelWithReporterResult,
  default_config, run_tree_parallel_with_reporter,
}
import dream_test/reporters/progress.{
  RunFinishedProgress, RunStartedProgress, line, new,
}
import dream_test/reporters/summary.{count}
import dream_test/types.{
  type AssertionResult, type RunReport, type Tree, failed, run_report,
}
import dream_test/unit.{describe, it}
import gleam/option.{Some}

pub fn tree() -> Tree(Nil) {
  types.tree("suite", Nil, [
    it("passes", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn main() {
  let total = 1
  let completed = 0

  let reporter = new()
  let write = fn(_s: String) { Nil }

  line(reporter, RunStartedProgress(total: total))
  |> write

  let parallel_result =
    run_tree_parallel_with_reporter(
      RunTreeParallelWithReporterConfig(
        config: default_config(),
        tree: tree(),
        progress_reporter: Some(reporter),
        write: write,
        total: total,
        completed: completed,
        runner_before_each_test: [],
        runner_after_each_test: [],
        outer_setups: [],
      ),
    )
  let RunTreeParallelWithReporterResult(
    results: results,
    hook_failures: hook_failures,
    completed: completed_after_suite,
    progress_reporter: _progress_reporter,
    outer_setups: _outer_setups,
  ) = parallel_result

  let report =
    run_report(
      tests: results,
      hook_failures: hook_failures,
      reporter_crashes: [],
    )

  // Count failed teardown hooks and stopped setups apart.
  let counts = count(report)

  line(
    reporter,
    RunFinishedProgress(
      completed: completed_after_suite,
      total: total,
      teardown_failed: counts.teardown_failed,
      setup_stopped: counts.setup_stopped,
    ),
  )
  |> write

  report
}

pub fn tests() {
  describe("Upgrading: a run with a progress reporter", [
    it("runs the tree, and its test passes", fn() {
      // Act
      let outcome = run_tree()

      // Assert
      case outcome {
        Ok(assertion) -> Ok(assertion)
        Error(reason) -> Error(reason)
      }
    }),
  ])
}

fn run_tree() -> Result(AssertionResult, String) {
  main()
  |> passed_and_failed
  |> should
  |> match_equal(#(1, False))
  |> require_match(
    "expected the one test of the tree to pass, and no failed teardown",
  )
}

/// The passed tests of the report, and whether the run failed, also by a
/// failed teardown hook.
fn passed_and_failed(report: RunReport) -> #(Int, Bool) {
  #(count(report).passed, failed(report))
}
