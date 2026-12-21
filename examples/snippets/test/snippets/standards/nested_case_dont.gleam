//// Match both inputs together instead of nesting a second case.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/int.{to_string}
import gleam/option.{None, Some}

pub fn handle(value1, value2) {
  case value1, value2 {
    Some(x), Ok(y) -> handle_value(x, y)
    Some(_), Error(e) -> handle_error(e)
    None, _ -> handle_none()
  }
}

pub fn tests() {
  describe("STANDARDS.md rule 1, joint patterns", [
    it("handles two values", fn() {
      // Act
      let result = handle(Some(1), Ok(2))

      // Assert
      result
      |> should
      |> match_equal("3")
      |> require_match("the joint pattern should add the two values")
    }),
  ])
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
