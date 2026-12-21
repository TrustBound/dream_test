import dream_test/coverage.{file_below_minimum, get_below_minimum_source_path}

pub fn cart_source_path() -> String {
  file_below_minimum(
    source_path: "src/app/cart.gleam",
    hit: 3,
    total: 10,
    lines_needed: 5,
  )
  |> get_below_minimum_source_path()
  // -> "src/app/cart.gleam"
}
