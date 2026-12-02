import dream_test/coverage/markdown.{render}
import dream_test/coverage/report.{new}

pub fn empty_table() -> String {
  render(new([]))
}
