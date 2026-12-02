import dream_test/internal/parallel.{run_tree_parallel}
import dream_test/matchers.{have_length, or_fail_with, should, succeed}
import dream_test/types.{ParallelConfig, report_tests}
import dream_test/unit.{describe, it}

pub fn tests() {
  let config = ParallelConfig(max_concurrency: 2, default_timeout_ms: 1000)

  describe("ParallelConfig", [
    it("can be constructed to customize execution", fn() {
      let tree =
        types.tree("Suite", Nil, [
          it("a", fn() { Ok(succeed()) }),
        ])

      run_tree_parallel(config, tree)
      |> report_tests
      |> should
      |> have_length(1)
      |> or_fail_with("expected one result")
    }),
  ])
}
