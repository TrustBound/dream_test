//// Assertions that fail, one of each kind, for the report that the guide
//// on matchers shows. The failing suite is `failing_tests`, so test
//// discovery runs only `tests`, which checks that every example fails.

import dream_test/matchers.{
  build_failure, contain, match_equal, match_ok, match_some, require_match,
  should, start_with,
}
import dream_test/reporters/summary.{count}
import dream_test/runner.{run, silent}
import dream_test/unit.{describe, it}
import gleam/dict.{get}
import gleam/option.{from_result}
import gleam/result.{try}
import gleam/string.{split}
import snippets.{divide}

pub fn failing_tests() {
  describe("Failures", [
    it("a different value", fn() {
      // Act
      let actual_value = split("a,b;c", ",")

      // Assert
      actual_value
      |> should
      |> match_equal(["a", "b", "c"])
      |> require_match("the string should split at each separator")
    }),
    it("an Error where an Ok was expected", fn() {
      // Act
      let actual_value = divide(1, 0)

      // Assert
      actual_value
      |> should
      |> match_ok()
      |> match_equal(0)
      |> require_match("1 / 0 should be Ok(0)")
    }),
    it("a None where a Some was expected", fn() {
      // Act
      let actual_value =
        dict.new()
        |> get("alice")
        |> from_result

      // Assert
      actual_value
      |> should
      |> match_some()
      |> match_equal(30)
      |> require_match("alice should be 30")
    }),
    it("a missing item", fn() {
      // Act
      let actual_value = [1, 2, 3]

      // Assert
      actual_value
      |> should
      |> contain(4)
      |> require_match("the list should hold 4")
    }),
    it("a string with another start", fn() {
      // Act
      let actual_value = "hello world"

      // Assert
      actual_value
      |> should
      |> start_with("HELLO")
      |> require_match("the text should start with HELLO")
    }),
    it("a failure from your own logic", fn() {
      // Act
      let actual_value = divide(9, 2)

      // Assert
      case actual_value {
        Ok(4) -> Ok(build_failure("9 / 2 should not round down"))
        _ -> Ok(build_failure("9 / 2 should be Ok"))
      }
    }),
    it("an Error from the test body", fn() {
      // Act
      use quotient <- try(divide(1, 0))

      // Assert
      quotient
      |> should
      |> match_equal(0)
      |> require_match("1 / 0 should be 0")
    }),
  ])
}

pub fn tests() {
  describe("The failure examples", [
    it("fail every test", fn() {
      // Act
      let report =
        runner.new([failing_tests()])
        |> silent()
        |> run()

      // Assert
      count(report).failed
      |> should
      |> match_equal(7)
      |> require_match("each of the seven examples should fail")
    }),
  ])
}
