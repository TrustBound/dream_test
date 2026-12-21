import dream_test/coverage_reports/html.{index}
import dream_test/coverage_reports/report.{LineCoverage, file, new}

pub fn index_page() -> String {
  new([
    file("src/a.gleam", [LineCoverage(line: 1, calls: 1)]),
  ])
  |> index()
  // -> "<!DOCTYPE html>\n<html lang=\"en\">\n..."
}
