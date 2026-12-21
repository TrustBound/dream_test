import dream_test/reporters/diff.{is_diff_useful}

pub fn two_lines_show_as_a_diff() -> Bool {
  is_diff_useful(expected: "a\nb", actual: "a\nc")
  // -> True
}

pub fn one_line_shows_as_two_lines() -> Bool {
  is_diff_useful(expected: "1", actual: "2")
  // -> False
}
