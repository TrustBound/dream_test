import dream_test/coverage_reports/report.{
  type FileCoverage, LineCoverage, add_ignored_ranges, file, ignored_range,
}
import gleam/option.{Some}

pub fn cart_file_with_debug_lines_ignored() -> FileCoverage {
  file("src/app/cart.gleam", [LineCoverage(line: 3, calls: 1)])
  |> add_ignored_ranges([
    ignored_range(first_line: 40, last_line: 44, reason: Some("debug only")),
  ])
}
