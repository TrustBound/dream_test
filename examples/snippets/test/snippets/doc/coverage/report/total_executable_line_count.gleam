import dream_test/coverage_reports/report.{
  LineCoverage, count_total_executable_lines, file, new,
}

pub fn executable_lines_in_all_files() -> Int {
  let cart_file =
    file("src/app/cart.gleam", [
      LineCoverage(line: 3, calls: 1),
      LineCoverage(line: 4, calls: 0),
    ])
  let types_file =
    file("src/app/types.gleam", [LineCoverage(line: 1, calls: 2)])
  new([cart_file, types_file])
  |> count_total_executable_lines()
  // -> 3
}
