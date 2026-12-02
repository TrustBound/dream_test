import dream_test/coverage/report.{ignored_first_line, ignored_range}
import gleam/option.{None}

pub fn range_starts_at_line_forty() -> Int {
  ignored_range(first_line: 40, last_line: 44, reason: None)
  |> ignored_first_line()
  // -> 40
}
