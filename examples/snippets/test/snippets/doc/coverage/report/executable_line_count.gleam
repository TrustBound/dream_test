import dream_test/coverage/report.{LineCoverage, executable_line_count, file}

pub fn two_lines_are_executable() -> Int {
  file("src/a.gleam", [
    LineCoverage(line: 1, calls: 3),
    LineCoverage(line: 2, calls: 0),
  ])
  |> executable_line_count()
  // -> 2
}
