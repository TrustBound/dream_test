import dream_test/coverage.{
  type CoverageError, new, set_minimum_percent_per_file,
  validate_minimum_per_file,
}
import dream_test/coverage_reports/report.{type CoverageReport}

pub fn check_each_file_against_fifty_percent(
  coverage_report: CoverageReport,
) -> Result(Nil, CoverageError) {
  new()
  |> set_minimum_percent_per_file(50.0)
  |> validate_minimum_per_file(coverage_report)
  // -> Error(FilesBelowMinimumPercent(minimum_percent: 50.0, files: [
  //      coverage.file_below_minimum(source_path: "src/app/cart.gleam",
  //        hit: 3, total: 10, lines_needed: 5),
  //    ]))
}
