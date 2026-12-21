import dream_test/coverage_reports/report.{new}
import dream_test/coverage_reports/text.{format_excluded_summary}
import gleam/option.{type Option}

pub fn nothing_was_excluded() -> Option(String) {
  new([])
  |> format_excluded_summary()
  // -> None
}
