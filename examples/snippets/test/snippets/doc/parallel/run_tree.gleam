import dream_test/internal/parallel.{
  type RunTreeParallelWithReporterResult, RunTreeConfig, default_config,
  run_tree,
}
import dream_test/matchers.{succeed}
import dream_test/types.{type AssertionResult, FixedContext}
import dream_test/unit.{it}
import gleam/option.{None}

fn passes() -> Result(AssertionResult, String) {
  Ok(succeed())
}

fn ignore(_text: String) -> Nil {
  Nil
}

pub fn run_suite_in_group() -> RunTreeParallelWithReporterResult {
  run_tree(
    RunTreeConfig(
      config: default_config(),
      groups: ["all"],
      name: "suite",
      tags: [],
      tests: [it("passes", passes)],
      context: FixedContext(Nil),
      progress_reporter: None,
      write: ignore,
      total: 1,
      completed: 0,
      runner_before_each_test: [],
      runner_after_each_test: [],
      outer_setups: [],
    ),
  )
}
