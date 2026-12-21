import dream_test/matchers.{succeed}
import dream_test/parallel.{
  RunTreeParallelWithReporterConfig, RunTreeParallelWithReporterResult,
  default_config, run_tree_parallel_with_reporter,
}
import dream_test/types.{type TestResult, type Tree}
import dream_test/unit.{it}
import gleam/option.{None}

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

pub fn main() -> List(TestResult) {
  let total = 1
  let completed = 0
  let parallel_result =
    run_tree_parallel_with_reporter(
      RunTreeParallelWithReporterConfig(
        config: default_config(),
        tree: tree(),
        progress_reporter: None,
        write: ignore,
        total: total,
        completed: completed,
        runner_before_each_test: [],
        runner_after_each_test: [],
        outer_setups: [],
      ),
    )
  let RunTreeParallelWithReporterResult(
    results: results,
    hook_failures: _hook_failures,
    completed: _completed_after_suite,
    progress_reporter: _progress_reporter,
    outer_setups: _outer_setups,
  ) = parallel_result
  results
}

fn ignore(_text: String) -> Nil {
  Nil
}
