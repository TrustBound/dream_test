import dream_test/coverage_reports/markdown.{render}
import dream_test/coverage_reports/report.{LineCoverage, file, new}

pub fn half_covered_table() -> String {
  new([
    file("src/a.gleam", [
      LineCoverage(line: 1, calls: 1),
      LineCoverage(line: 2, calls: 0),
    ]),
  ])
  |> render()
  // -> "## Coverage\n\n| File | Lines | Cover | Missing | Excluded |\n| --- | ---: | ---: | --- | --- |\n| src/a.gleam | 1/2 | 50.0% | 2 |  |\n| Total | 1/2 | 50.0% |  |  |\n"
}
