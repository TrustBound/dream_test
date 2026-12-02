import dream_test/coverage/report.{file, source_path}

pub fn source_path_of_cart_file() -> String {
  file("src/app/cart.gleam", [])
  |> source_path()
  // -> "src/app/cart.gleam"
}
