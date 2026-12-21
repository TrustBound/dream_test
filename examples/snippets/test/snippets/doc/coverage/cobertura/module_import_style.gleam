import dream_test/coverage_reports/cobertura.{render}
import dream_test/coverage_reports/report.{new}

pub fn empty_report_xml() -> String {
  render(report: new([]), timestamp: 0)
}
