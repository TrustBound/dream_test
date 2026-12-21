import dream_test/coverage_reports/report.{
  type CoverageReport, LineCoverage, file, new,
}

pub fn report_with_one_file() -> CoverageReport {
  new([
    file("src/app/cart.gleam", [LineCoverage(line: 3, calls: 1)]),
  ])
}
