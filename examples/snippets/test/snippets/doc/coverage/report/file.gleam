import dream_test/coverage_reports/report.{type FileCoverage, LineCoverage, file}

pub fn cart_file_with_sorted_lines() -> FileCoverage {
  file("src/app/cart.gleam", [
    LineCoverage(line: 4, calls: 0),
    LineCoverage(line: 3, calls: 2),
  ])
  // lines are stored as line 3, then line 4
}
