import dream_test/coverage/report.{LineCoverage, file}
import dream_test/internal/coverage/format.{missed_lines}

pub fn missed_lines_of_file() -> List(String) {
  file("src/a.gleam", [
    LineCoverage(line: 12, calls: 0),
    LineCoverage(line: 13, calls: 0),
    LineCoverage(line: 20, calls: 0),
  ])
  |> missed_lines()
  // -> ["12-13", "20"]
}
