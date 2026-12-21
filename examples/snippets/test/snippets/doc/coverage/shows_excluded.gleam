import dream_test/coverage.{is_showing_excluded, new, set_show_excluded}

pub fn show_excluded_is_on() -> Bool {
  new()
  |> set_show_excluded()
  |> is_showing_excluded()
  // -> True
}
