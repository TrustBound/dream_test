import dream_test/coverage.{
  type CoverageError, new, set_minimum_percent, validate_minimum,
}
import dream_test/coverage_reports/report.{type CoverageReport}

pub fn check_total_against_eighty_percent(
  coverage_report: CoverageReport,
) -> Result(Nil, CoverageError) {
  new()
  |> set_minimum_percent(80.0)
  |> validate_minimum(coverage_report)
  // -> Error(BelowMinimumPercent(hit: 1567, total: 2230,
  //      minimum_percent: 80.0, lines_needed: 1784))
}
