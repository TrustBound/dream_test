import dream_test/coverage_reports/report.{
  type IgnoredRange, add_ignored_ranges, file, get_ignored_ranges, ignored_range,
}
import gleam/option.{None}

pub fn ignored_ranges_of_cart_file() -> List(IgnoredRange) {
  file("src/app/cart.gleam", [])
  |> add_ignored_ranges([
    ignored_range(first_line: 71, last_line: 71, reason: None),
  ])
  |> get_ignored_ranges()
  // -> [report.ignored_range(first_line: 71, last_line: 71, reason: None)]
}
