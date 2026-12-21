import dream_test/coverage_reports/report.{type IgnoredRange, ignored_range}
import gleam/option.{Some}

pub fn debug_only_range() -> IgnoredRange {
  ignored_range(first_line: 40, last_line: 44, reason: Some("debug only"))
}
