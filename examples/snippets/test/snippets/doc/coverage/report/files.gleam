import dream_test/coverage_reports/report.{
  type FileCoverage, LineCoverage, file, files, new,
}

pub fn files_of_report() -> List(FileCoverage) {
  let cart_file = file("src/app/cart.gleam", [LineCoverage(line: 3, calls: 1)])
  new([cart_file])
  |> files()
  // -> [cart_file]
}
