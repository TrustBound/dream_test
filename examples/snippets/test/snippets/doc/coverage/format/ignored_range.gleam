import dream_test/coverage_reports/report.{ignored_range}
import dream_test/coverage_reports/text.{format_ignored_range}
import gleam/option.{Some}

pub fn debug_only_range_text() -> String {
  ignored_range(first_line: 40, last_line: 44, reason: Some("debug only"))
  |> format_ignored_range()
  // -> "40-44 (debug only)"
}
