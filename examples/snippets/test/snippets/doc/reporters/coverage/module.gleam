import dream_test/coverage.{type CoverageError, finish, new, start}
import dream_test/reporters/coverage.{render} as _
import gleam/io.{print}
import gleam/result.{map, try}

pub fn print_coverage_table(
  run_my_tests: fn() -> Nil,
) -> Result(Nil, CoverageError) {
  let config = new()
  use session <- try(start(config))
  run_my_tests()
  use coverage_report <- map(finish(session))
  print(render(report: coverage_report, config: config))
}
