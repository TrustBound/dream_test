import dream_test/coverage.{finish, new, omit_lcov, start}
import dream_test/matchers.{match_substring, require_match, should}
import dream_test/reporters/coverage.{render} as _
import dream_test/unit.{describe, it}
import snippets.{add}
import snippets/utils/coverage_lock.{with_coverage_lock}

pub fn tests() {
  describe("Coverage without the runner", [
    it("measures the code that runs between start and finish", fn() {
      // Act
      let actual_value = with_coverage_lock(coverage_table)

      // Assert
      actual_value
      |> should
      |> match_substring("src/snippets.gleam")
      |> require_match("the table should list src/snippets.gleam")
    }),
  ])
}

fn coverage_table() -> String {
  let config =
    new()
    |> omit_lcov()
  let assert Ok(session) = start(config)
  let _sum = add(1, 2)
  let assert Ok(coverage_report) = finish(session)
  render(report: coverage_report, config: config)
}
