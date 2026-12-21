import dream_test/coverage_reports/markdown.{render}
import dream_test/coverage_reports/report.{new}

pub fn empty_table() -> String {
  render(new([]))
}
