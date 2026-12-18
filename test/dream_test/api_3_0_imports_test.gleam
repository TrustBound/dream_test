//// Code written for Dream Test 3.0.0 still compiles and runs on 3.1:
//// a minor release breaks nothing (rule 12.5). Each import here is the
//// import of the 3.0.0 docs.

import dream_test/coverage/format
import dream_test/gherkin/step_trie.{CapturedInt, StepMatch}
import dream_test/gherkin/types.{GivenPhase}
import dream_test/matchers.{be_equal, or_fail_with, should, succeed}
import dream_test/parallel.{ParallelConfig}
import dream_test/reporters/hook_failures
import dream_test/sandbox.{SandboxCompleted, SandboxConfig}
import dream_test/types as dream_types
import dream_test/unit.{describe, it}
import gleam/list
import gleam/option.{Some}

pub fn tests() {
  describe("code written for Dream Test 3.0.0", [
    it("runs a tree with a config built from dream_test/parallel", fn() {
      // Arrange
      let config = ParallelConfig(max_concurrency: 2, default_timeout_ms: 1000)
      let tree =
        dream_types.tree("Suite", Nil, [
          it("a", fn() { Ok(succeed()) }),
          it("b", fn() { Ok(succeed()) }),
        ])

      // Act
      let results =
        parallel.run_tree_parallel(config, tree)
        |> dream_types.report_tests

      // Assert
      results
      |> list.length
      |> should
      |> be_equal(2)
      |> or_fail_with("both tests of the tree must run")
    }),
    it("runs a function in a sandbox with its input", fn() {
      // Arrange
      let config = SandboxConfig(timeout_ms: 1000, show_crash_reports: False)

      // Act
      let result = sandbox.run_isolated(config, fn(number) { number * 2 }, 21)

      // Assert
      result
      |> should
      |> be_equal(SandboxCompleted(42))
      |> or_fail_with("the sandbox must return the value of the function")
    }),
    it("finds a step and its captured number in a step trie", fn() {
      // Arrange
      let assert Ok(trie) =
        step_trie.new()
        |> step_trie.insert(GivenPhase, "I have {int} apples", "apples")

      // Act
      let found = step_trie.lookup(trie, GivenPhase, "I have 3 apples")

      // Assert
      found
      |> should
      |> be_equal(
        Some(StepMatch(handler: "apples", captures: [CapturedInt(3)])),
      )
      |> or_fail_with("the step must match with its number")
    }),
    it("writes coverage numbers and hook failures as text", fn() {
      // Act
      let texts = #(
        format.line_counts(hit: 3, total: 4),
        hook_failures.format(failures: []),
      )

      // Assert
      texts
      |> should
      |> be_equal(#("3/4", ""))
      |> or_fail_with("the formatters must work from their 3.0.0 modules")
    }),
  ])
}
