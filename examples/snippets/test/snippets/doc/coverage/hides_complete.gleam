import dream_test/coverage.{is_hiding_complete, new, omit_complete_files}

pub fn hide_complete_is_on() -> Bool {
  new()
  |> omit_complete_files()
  |> is_hiding_complete()
  // -> True
}
