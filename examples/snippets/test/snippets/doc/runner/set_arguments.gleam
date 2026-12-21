import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/runner.{new, run, set_arguments, silent}
import dream_test/types.{get_tests}
import dream_test/unit.{describe, it}
import gleam/list.{length}

pub fn tests() {
  describe("Host arguments", [
    it("selects one nested test", fn() {
      // Arrange
      let checks = describe("Shop", [it("add", pass), it("remove", pass)])
      // Act
      let actual =
        new([checks])
        |> set_arguments(["--only", "Shop/add"])
        |> silent
        |> run
        |> get_tests
        |> length
      // Assert
      actual
      |> should
      |> match_equal(1)
      |> require_match("selects one nested test")
    }),
  ])
}

fn pass() {
  // Act
  let outcome = succeed()
  // Assert
  Ok(outcome)
}
