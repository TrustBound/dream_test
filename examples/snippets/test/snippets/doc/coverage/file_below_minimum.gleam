import dream_test/coverage.{type FileBelowMinimum, file_below_minimum}

pub fn cart_below_minimum() -> FileBelowMinimum {
  file_below_minimum(
    source_path: "src/app/cart.gleam",
    hit: 3,
    total: 10,
    lines_needed: 5,
  )
}
