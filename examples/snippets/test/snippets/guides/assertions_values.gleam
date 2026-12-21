import dream_test/matchers.{
  build_failure, contain, match_between, match_empty, match_equal, match_error,
  match_false, match_length, match_none, match_ok, match_some, match_substring,
  require_match, should, start_with, succeed,
}
import dream_test/unit.{describe, group, it}
import gleam/dict.{from_list, get, new}
import gleam/list.{filter, is_empty}
import gleam/option.{from_result}
import gleam/string.{inspect, length, split, uppercase}
import snippets.{divide}

pub fn tests() {
  describe("Matchers", [
    group("equality and booleans", [
      it("compares whole values", fn() {
        // Act
        let actual_value = split("a,b,c", ",")

        // Assert
        actual_value
        |> should
        |> match_equal(["a", "b", "c"])
        |> require_match("the string should split at each comma")
      }),
      it("checks a Bool", fn() {
        // Act
        let actual_value = is_empty([1])

        // Assert
        actual_value
        |> should
        |> match_false()
        |> require_match("a list with one item is not empty")
      }),
    ]),
    group("Result and Option", [
      it("unwraps an Ok, then checks the value", fn() {
        // Act
        let actual_value = divide(10, 2)

        // Assert
        actual_value
        |> should
        |> match_ok()
        |> match_equal(5)
        |> require_match("10 / 2 should be Ok(5)")
      }),
      it("unwraps an Error, then checks the error", fn() {
        // Act
        let actual_value = divide(1, 0)

        // Assert
        actual_value
        |> should
        |> match_error()
        |> match_substring("zero")
        |> require_match("the error should name the zero")
      }),
      it("unwraps a Some", fn() {
        // Act
        let actual_value =
          from_list([#("alice", 30)])
          |> get("alice")
          |> from_result

        // Assert
        actual_value
        |> should
        |> match_some()
        |> match_equal(30)
        |> require_match("alice should be 30")
      }),
      it("checks a None", fn() {
        // Act
        let actual_value = from_result(get(new(), "bob"))

        // Assert
        actual_value
        |> should
        |> match_none()
        |> require_match("an empty dict has no bob")
      }),
    ]),
    group("lists, strings and numbers", [
      it("finds an item and counts the items", fn() {
        // Act
        let actual_value = [1, 2, 3]

        // Assert
        actual_value
        |> should
        |> contain(2)
        |> match_length(3)
        |> require_match("the list should hold 2, and three items")
      }),
      it("checks an empty list", fn() {
        // Act
        let actual_value = filter([1, 3, 5], int_is_even)

        // Assert
        actual_value
        |> should
        |> match_empty()
        |> require_match("no odd number is even")
      }),
      it("checks the start of a string", fn() {
        // Act
        let actual_value = uppercase("hello world")

        // Assert
        actual_value
        |> should
        |> start_with("HELLO")
        |> require_match("the text should start with HELLO")
      }),
      it("checks a range", fn() {
        // Act
        let actual_value = length("hello")

        // Assert
        actual_value
        |> should
        |> match_between(1, 10)
        |> require_match("the length should be between 1 and 10")
      }),
    ]),
    group("your own logic", [
      it("passes or fails with a case", fn() {
        // Act
        let actual_value = divide(9, 3)

        // Assert
        assert_quotient(actual_value)
      }),
    ]),
  ])
}

fn int_is_even(value: Int) -> Bool {
  value % 2 == 0
}

fn assert_quotient(actual_value) {
  case actual_value {
    Ok(3) -> Ok(succeed())
    Ok(other) -> Ok(build_failure("expected 3, got " <> inspect(other)))
    Error(message) -> Ok(build_failure(message))
  }
}
