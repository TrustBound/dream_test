import dream_test/coverage_reports/report.{
  type CoverageReport, LineCoverage, add_excluded_files, excluded_file, file,
  new,
}
import gleam/option.{Some}

pub fn report_with_generated_file_excluded() -> CoverageReport {
  let cart_file = file("src/app/cart.gleam", [LineCoverage(line: 3, calls: 1)])
  new([cart_file])
  |> add_excluded_files([
    excluded_file(
      source_path: "src/app/generated/db.gleam",
      pattern: "src/app/generated/**",
      reason: Some("generated code"),
    ),
  ])
}
