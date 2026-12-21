//// Code written for Dream Test 3.0.0 still compiles and runs on 3.1:
//// a minor release breaks nothing (rule 12.5). Each import here is the
//// import of the 3.0.0 docs.

import dream_test/coverage_reports/text.{format_line_counts}
import dream_test/gherkin/step_trie.{CapturedInt, StepMatch, insert, lookup, new}
import dream_test/gherkin/types.{GivenPhase}
import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/parallel.{ParallelConfig, run_tree_parallel}
import dream_test/reporters/hook_failures.{format}
import dream_test/sandbox.{SandboxCompleted, SandboxConfig, run_isolated}
import dream_test/types.{get_tests} as dream_types
import dream_test/unit.{describe, it}
import gleam/list.{length}
import gleam/option.{Some}

pub fn tests() {
  describe("code written for Dream Test 3.0.0", [
    it("runs a tree with a config built from dream_test/parallel", fn() {
      // Arrange
      let config = ParallelConfig(max_concurrency: 2, default_timeout_ms: 1000)
      let tree =
        dream_types.tree("Suite", Nil, [
          it("a", fn() {
            // Act
            let outcome = succeed()

            // Assert
            Ok(outcome)
          }),
          it("b", fn() {
            // Act
            let outcome = succeed()

            // Assert
            Ok(outcome)
          }),
        ])

      // Act
      let results =
        run_tree_parallel(config, tree)
        |> get_tests

      // Assert
      results
      |> length
      |> should
      |> match_equal(2)
      |> require_match("both tests of the tree must run")
    }),
    it("runs a function in a sandbox with its input", fn() {
      // Arrange
      let config = SandboxConfig(timeout_ms: 1000, show_crash_reports: False)

      // Act
      let result = run_isolated(config, fn(number) { number * 2 }, 21)

      // Assert
      result
      |> should
      |> match_equal(SandboxCompleted(42))
      |> require_match("the sandbox must return the value of the function")
    }),
    it("finds a step and its captured number in a step trie", fn() {
      // Arrange
      let assert Ok(trie) =
        new()
        |> insert(GivenPhase, "I have {int} apples", "apples")

      // Act
      let found = lookup(trie, GivenPhase, "I have 3 apples")

      // Assert
      found
      |> should
      |> match_equal(
        Some(StepMatch(handler: "apples", captures: [CapturedInt(3)])),
      )
      |> require_match("the step must match with its number")
    }),
    it("writes coverage numbers and hook failures as text", fn() {
      // Act
      let texts = #(format_line_counts(hit: 3, total: 4), format(failures: []))

      // Assert
      texts
      |> should
      |> match_equal(#("3/4", ""))
      |> require_match("the formatters must work from their 3.0.0 modules")
    }),
  ])
}
