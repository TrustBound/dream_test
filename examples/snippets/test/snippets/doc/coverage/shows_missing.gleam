import dream_test/coverage.{new, show_missing, shows_missing}

pub fn show_missing_is_on() -> Bool {
  new()
  |> show_missing()
  |> shows_missing()
  // -> True
}
