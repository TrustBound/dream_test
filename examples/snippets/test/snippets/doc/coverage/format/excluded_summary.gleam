import dream_test/coverage/format.{excluded_summary}
import dream_test/coverage/report.{new}
import gleam/option.{type Option}

pub fn nothing_was_excluded() -> Option(String) {
  new([])
  |> excluded_summary()
  // -> None
}
