import dream_test/coverage.{file_below_minimum, get_below_minimum_total}

pub fn cart_total_lines() -> Int {
  file_below_minimum(
    source_path: "src/app/cart.gleam",
    hit: 3,
    total: 10,
    lines_needed: 5,
  )
  |> get_below_minimum_total()
  // -> 10
}
