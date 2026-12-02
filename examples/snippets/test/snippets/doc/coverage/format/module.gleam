import dream_test/internal/coverage/format.{percent}

pub fn ninety_percent() -> String {
  percent(hit: 18, total: 20)
  // -> "90.0%"
}
