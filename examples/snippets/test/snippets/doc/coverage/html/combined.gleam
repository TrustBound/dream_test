import dream_test/coverage_reports/html.{combined}
import dream_test/coverage_reports/report.{LineCoverage, file, new}
import gleam/dict.{from_list}

pub fn combined_page() -> String {
  let coverage_report =
    new([
      file("src/a.gleam", [LineCoverage(line: 1, calls: 1)]),
    ])
  combined(
    report: coverage_report,
    sources: from_list([#("src/a.gleam", "pub fn a() { 1 }\n")]),
  )
  // -> "<!DOCTYPE html>\n<html lang=\"en\">\n..."
}
