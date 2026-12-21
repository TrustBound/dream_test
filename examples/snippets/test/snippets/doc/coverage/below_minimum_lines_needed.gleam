import dream_test/coverage.{file_below_minimum, get_lines_needed}

pub fn cart_lines_needed() -> Int {
  file_below_minimum(
    source_path: "src/app/cart.gleam",
    hit: 3,
    total: 10,
    lines_needed: 5,
  )
  |> get_lines_needed()
  // -> 5
}
