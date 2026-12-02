import dream_test/coverage.{new, show_excluded, shows_excluded}

pub fn show_excluded_is_on() -> Bool {
  new()
  |> show_excluded()
  |> shows_excluded()
  // -> True
}
