import dream_test/coverage.{omit_lcov}
import dream_test/coverage_reports/report.{LineCoverage, file}
import dream_test/reporters/coverage.{render} as _

pub fn table_of_one_file() -> String {
  let coverage_report =
    report.new([
      file("src/a.gleam", [
        LineCoverage(line: 1, calls: 1),
        LineCoverage(line: 2, calls: 0),
      ]),
    ])

  render(report: coverage_report, config: coverage.new() |> omit_lcov())
  // -> "\nCoverage\nFile         Lines  Cover\nsrc/a.gleam  1/2    50.0%\nTotal        1/2    50.0%\n"
}
