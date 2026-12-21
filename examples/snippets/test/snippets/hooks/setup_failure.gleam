import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/runner.{new, run, silent}
import dream_test/types.{SetupFailed, get_tests}
import dream_test/unit.{before_each, describe, it}
import gleam/io.{println}
import gleam/list.{map}

pub fn setup_failure_tests() {
  describe("Setup failures", [
    before_each(fn() { Error("could not connect to database") }),
    it("will not run", fn() {
      // This won't execute.

      // Act
      println("nope")

      // Assert
      Ok(succeed())
    }),
  ])
}

pub fn tests() {
  describe("Setup failure example", [
    it("reports the test as SetupFailed without running its body", fn() {
      // Act
      let actual_value =
        new([setup_failure_tests()])
        |> silent()
        |> run()
        |> get_tests
        |> map(fn(result) { result.status })

      // Assert
      actual_value
      |> should
      |> match_equal([SetupFailed])
      |> require_match("expected one SetupFailed result")
    }),
  ])
}
