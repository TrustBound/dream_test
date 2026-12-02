import dream_test/reporters/diff.{type DiffLine, lines}

pub fn one_changed_line() -> List(DiffLine) {
  lines(expected: "a\nb\nc", actual: "a\nB\nc")
  // -> [Same("a"), Removed("b"), Added("B"), Same("c")]
}
