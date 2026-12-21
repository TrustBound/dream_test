//// Text of more than one line in the text reporters.
////
//// A reporter writes a value after a label, such as `Message: `. When the
//// value has more than one line, each line after the first starts at the
//// column of the value, so that the lines stay together under the label.

import gleam/string.{length, repeat, replace, split, split_once}

/// `text` with `margin` before each line after the first. A `\r\n` line
/// ending becomes `\n`. An empty line gets no margin, so that no line ends
/// with spaces. A text of one line is the same text.
pub fn format_continuation(text: String, margin: String) -> String {
  case split_once(replace(text, "\r\n", "\n"), "\n") {
    Ok(#(first, rest)) -> first <> walk_lines(split(rest, "\n"), margin)
    Error(Nil) -> text
  }
}

/// The spaces that put a line at the column after `label`.
pub fn get_margin_after(label: String) -> String {
  repeat(" ", length(label))
}

/// Each line on a new line after `margin`, or on a new line alone when it
/// is empty.
fn walk_lines(lines: List(String), margin: String) -> String {
  case lines {
    [] -> ""
    ["", ..rest] -> "\n" <> walk_lines(rest, margin)
    [line, ..rest] -> "\n" <> margin <> line <> walk_lines(rest, margin)
  }
}
