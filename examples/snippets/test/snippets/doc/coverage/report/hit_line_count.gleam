import dream_test/coverage_reports/report.{LineCoverage, count_hit_lines, file}

pub fn one_line_was_hit() -> Int {
  file("src/a.gleam", [
    LineCoverage(line: 1, calls: 3),
    LineCoverage(line: 2, calls: 0),
  ])
  |> count_hit_lines()
  // -> 1
}
