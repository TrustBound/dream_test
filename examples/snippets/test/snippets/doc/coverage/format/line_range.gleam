import dream_test/internal/coverage/format.{line_range}

pub fn lines_twelve_to_thirteen() -> String {
  line_range(first: 12, last: 13)
  // -> "12-13"
}
