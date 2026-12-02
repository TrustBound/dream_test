import dream_test/coverage/cobertura.{render}
import dream_test/coverage/report.{new}

pub fn empty_report_xml() -> String {
  render(report: new([]), timestamp: 0)
}
