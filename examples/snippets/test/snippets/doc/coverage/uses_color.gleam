import dream_test/coverage.{color, is_color_enabled, new}

pub fn color_is_on() -> Bool {
  new()
  |> color()
  |> is_color_enabled()
  // -> True
}
