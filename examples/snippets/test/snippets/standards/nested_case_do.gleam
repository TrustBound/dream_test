//// The "Do" example of rule 1 of STANDARDS.md: the inner `case` is in a
//// named helper function.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/int.{to_string}
import gleam/option.{None, Some}

pub fn handle(value1, value2) {
  case value1 {
    Some(x) -> handle_with_value(x, value2)
    None -> handle_none()
  }
}

pub fn tests() {
  describe("STANDARDS.md rule 1, Do: a named helper", [
    it("handles an error of the second value", fn() {
      // Act
      let result = handle(Some(1), Error("no value"))

      // Assert
      result
      |> should
      |> match_equal("error: no value")
      |> require_match("the helper should handle the error")
    }),
  ])
}

fn handle_with_value(x, value2) {
  case value2 {
    Ok(y) -> handle_value(x, y)
    Error(e) -> handle_error(e)
  }
}

fn handle_value(first: Int, second: Int) -> String {
  to_string(first + second)
}

fn handle_error(error: String) -> String {
  "error: " <> error
}

fn handle_none() -> String {
  "none"
}
