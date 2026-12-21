import dream_test/coverage_reports/report.{
  type LineCoverage, LineCoverage, file, lines,
}

pub fn lines_of_file() -> List(LineCoverage) {
  file("src/a.gleam", [LineCoverage(line: 3, calls: 1)])
  |> lines()
  // -> [LineCoverage(line: 3, calls: 1)]
}
