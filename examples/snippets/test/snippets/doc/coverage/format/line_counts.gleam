import dream_test/internal/coverage/format.{line_counts}

pub fn eighteen_of_twenty() -> String {
  line_counts(hit: 18, total: 20)
  // -> "18/20"
}
