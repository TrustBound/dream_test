import dream_test/reporters/diff.{type DiffLine, lines}

pub fn final_newline_lines() -> List(DiffLine) {
  lines(expected: "a\nb\n", actual: "a\nb")
  // -> [Same("a"), Removed("b"), Added("b"), NoNewlineAtEnd]
}
