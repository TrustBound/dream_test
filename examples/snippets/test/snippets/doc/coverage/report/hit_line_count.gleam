import dream_test/coverage/report.{LineCoverage, file, hit_line_count}

pub fn one_line_was_hit() -> Int {
  file("src/a.gleam", [
    LineCoverage(line: 1, calls: 3),
    LineCoverage(line: 2, calls: 0),
  ])
  |> hit_line_count()
  // -> 1
}
