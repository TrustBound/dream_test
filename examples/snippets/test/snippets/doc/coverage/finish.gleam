import app/cart.{total}
import dream_test/coverage.{finish, new, start}
import dream_test/coverage_reports/report.{type CoverageReport}

pub fn measure_my_tests() -> #(Bool, CoverageReport) {
  let assert Ok(session) = start(new())
  let tests_passed = run_my_tests()
  let assert Ok(coverage_report) = finish(session)
  #(tests_passed, coverage_report)
}

fn run_my_tests() -> Bool {
  total([10, 20]) == 30
}
