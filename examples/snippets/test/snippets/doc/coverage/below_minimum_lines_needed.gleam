import dream_test/coverage.{below_minimum_lines_needed, file_below_minimum}

pub fn cart_lines_needed() -> Int {
  file_below_minimum(
    source_path: "src/app/cart.gleam",
    hit: 3,
    total: 10,
    lines_needed: 5,
  )
  |> below_minimum_lines_needed()
  // -> 5
}
