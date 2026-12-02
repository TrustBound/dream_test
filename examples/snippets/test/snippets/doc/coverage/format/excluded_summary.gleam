import dream_test/coverage/report.{new}
import dream_test/internal/coverage/format.{excluded_summary}
import gleam/option.{type Option}

pub fn nothing_was_excluded() -> Option(String) {
  new([])
  |> excluded_summary()
  // -> None
}
