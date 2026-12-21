import dream_test/coverage_reports/report.{file, get_source_path}

pub fn source_path_of_cart_file() -> String {
  file("src/app/cart.gleam", [])
  |> get_source_path()
  // -> "src/app/cart.gleam"
}
