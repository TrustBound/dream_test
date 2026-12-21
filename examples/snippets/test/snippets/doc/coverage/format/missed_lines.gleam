import dream_test/coverage_reports/report.{LineCoverage, file}
import dream_test/coverage_reports/text.{format_missed_lines}

pub fn missed_lines_of_file() -> List(String) {
  file("src/a.gleam", [
    LineCoverage(line: 12, calls: 0),
    LineCoverage(line: 13, calls: 0),
    LineCoverage(line: 20, calls: 0),
  ])
  |> format_missed_lines()
  // -> ["12-13", "20"]
}
