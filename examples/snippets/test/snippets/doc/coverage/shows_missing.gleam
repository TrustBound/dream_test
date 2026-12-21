import dream_test/coverage.{is_showing_missing, new, set_show_missing}

pub fn show_missing_is_on() -> Bool {
  new()
  |> set_show_missing()
  |> is_showing_missing()
  // -> True
}
