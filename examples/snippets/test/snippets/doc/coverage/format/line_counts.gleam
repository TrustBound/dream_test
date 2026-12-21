import dream_test/coverage_reports/text.{format_line_counts}

pub fn eighteen_of_twenty() -> String {
  format_line_counts(hit: 18, total: 20)
  // -> "18/20"
}
