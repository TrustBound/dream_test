import dream_test/coverage_reports/report.{get_ignored_reason, ignored_range}
import gleam/option.{type Option, Some}

pub fn range_reason_is_debug_only() -> Option(String) {
  ignored_range(first_line: 40, last_line: 44, reason: Some("debug only"))
  |> get_ignored_reason()
  // -> Some("debug only")
}
