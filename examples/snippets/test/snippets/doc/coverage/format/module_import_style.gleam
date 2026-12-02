import dream_test/internal/coverage/format.{percent}

pub fn all_lines_ran() -> String {
  percent(hit: 20, total: 20)
  // -> "100.0%"
}
