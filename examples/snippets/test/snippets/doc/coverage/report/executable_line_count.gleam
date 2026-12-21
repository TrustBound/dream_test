import dream_test/coverage_reports/report.{
  LineCoverage, count_executable_lines, file,
}

pub fn two_lines_are_executable() -> Int {
  file("src/a.gleam", [
    LineCoverage(line: 1, calls: 3),
    LineCoverage(line: 2, calls: 0),
  ])
  |> count_executable_lines()
  // -> 2
}
