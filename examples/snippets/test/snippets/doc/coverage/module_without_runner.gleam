import app/cart.{total}
import dream_test/coverage.{finish, new, start}
import dream_test/reporters/coverage.{render} as _
import gleam/bool.{to_string}
import gleam/io.{print, println}

pub fn measure_and_print_coverage() -> Nil {
  let config = new()
  let assert Ok(session) = start(config)
  let tests_passed = run_my_tests()
  let assert Ok(coverage_report) = finish(session)
  println("Tests passed: " <> to_string(tests_passed))
  print(render(report: coverage_report, config: config))
}

fn run_my_tests() -> Bool {
  total([10, 20]) == 30
}
