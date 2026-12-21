import dream_test/coverage_reports/report.{
  type CoverageReport, LineCoverage, add_inexact_line_files, file, new,
}

pub fn report_with_inexact_cart_lines() -> CoverageReport {
  let cart_file = file("src/app/cart.gleam", [LineCoverage(line: 3, calls: 1)])
  new([cart_file])
  |> add_inexact_line_files(["src/app/cart.gleam"])
}
