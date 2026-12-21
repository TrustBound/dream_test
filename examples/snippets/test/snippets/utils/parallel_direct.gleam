import dream_test/matchers.{match_length, require_match, should, succeed}
import dream_test/parallel.{default_config, run_tree_parallel}
import dream_test/types.{get_tests}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("Parallel executor", [
    it("can run a tree and return a report of the results", fn() {
      // Arrange
      let tree =
        types.tree("Suite", Nil, [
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
      let actual_value =
        run_tree_parallel(default_config(), tree)
        |> get_tests

      // Assert
      actual_value
      |> should
      |> match_length(2)
      |> require_match("expected two results")
    }),
  ])
}
