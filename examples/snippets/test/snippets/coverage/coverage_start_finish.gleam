import dream_test/coverage.{finish, new, no_lcov, start}
import dream_test/matchers.{contain_string, or_fail_with, should}
import dream_test/reporters/coverage.{render} as _
import dream_test/unit.{describe, it}
import snippets.{add}
import snippets/utils/coverage_lock.{with_coverage_lock}

pub fn tests() {
  describe("Coverage without the runner", [
    it("measures the code that runs between start and finish", fn() {
      with_coverage_lock(coverage_table)
      |> should
      |> contain_string("src/snippets.gleam")
      |> or_fail_with("the table should list src/snippets.gleam")
    }),
  ])
}

fn coverage_table() -> String {
  let config =
    new()
    |> no_lcov()
  let assert Ok(session) = start(config)
  let _sum = add(1, 2)
  let assert Ok(coverage_report) = finish(session)
  render(report: coverage_report, config: config)
}
