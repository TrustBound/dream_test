import dream_test/coverage/report.{
  add_inexact_line_files, inexact_line_files, new,
}

pub fn inexact_line_files_of_report() -> List(String) {
  new([])
  |> add_inexact_line_files(["src/app/cart.gleam"])
  |> inexact_line_files()
  // -> ["src/app/cart.gleam"]
}
