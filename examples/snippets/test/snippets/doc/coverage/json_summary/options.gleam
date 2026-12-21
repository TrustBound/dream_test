import dream_test/coverage_reports/json_summary.{options, render}
import dream_test/coverage_reports/report.{type CoverageReport}

pub fn render_without_minimums(coverage_report: CoverageReport) -> String {
  render(report: coverage_report, options: options())
}
