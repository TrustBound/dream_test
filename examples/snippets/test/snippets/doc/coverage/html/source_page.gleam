import dream_test/coverage_reports/html.{format_source_page}
import dream_test/coverage_reports/report.{LineCoverage, file}

pub fn source_page_of_file() -> String {
  file("src/a.gleam", [LineCoverage(line: 1, calls: 2)])
  |> format_source_page(source: "pub fn a() { 1 }\n")
  // -> "<!DOCTYPE html>\n<html lang=\"en\">\n..."
}
