import dream_test/coverage.{hide_complete, hides_complete, new}

pub fn hide_complete_is_on() -> Bool {
  new()
  |> hide_complete()
  |> hides_complete()
  // -> True
}
