import dream_test/matchers.{match_length, require_match, should, succeed}
import dream_test/parallel.{ParallelConfig, run_tree_parallel}
import dream_test/types.{get_tests}
import dream_test/unit.{describe, it}

pub fn tests() {
  let config = ParallelConfig(max_concurrency: 2, default_timeout_ms: 1000)

  describe("ParallelConfig", [
    it("can be constructed to customize execution", fn() {
      // Arrange
      let tree =
        types.tree("Suite", Nil, [
          it("a", fn() {
            // Act
            let outcome = succeed()

            // Assert
            Ok(outcome)
          }),
        ])

      // Act
      let actual_value =
        run_tree_parallel(config, tree)
        |> get_tests

      // Assert
      actual_value
      |> should
      |> match_length(1)
      |> require_match("expected one result")
    }),
  ])
}
