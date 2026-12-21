import dream_test/coverage_reports/text.{format_line_range}

pub fn lines_twelve_to_thirteen() -> String {
  format_line_range(first: 12, last: 13)
  // -> "12-13"
}
