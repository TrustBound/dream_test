import dream_test/coverage_reports/report.{
  add_inexact_line_files, get_inexact_line_files, new,
}

pub fn inexact_line_files_of_report() -> List(String) {
  new([])
  |> add_inexact_line_files(["src/app/cart.gleam"])
  |> get_inexact_line_files()
  // -> ["src/app/cart.gleam"]
}
