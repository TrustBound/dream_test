import dream_test/coverage.{color, new, uses_color}

pub fn color_is_on() -> Bool {
  new()
  |> color()
  |> uses_color()
  // -> True
}
