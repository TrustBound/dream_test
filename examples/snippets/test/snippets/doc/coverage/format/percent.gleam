import dream_test/internal/coverage/format.{percent}

pub fn percent_rounds_down() -> String {
  percent(hit: 58, total: 60)
  // -> "96.6%"
}
