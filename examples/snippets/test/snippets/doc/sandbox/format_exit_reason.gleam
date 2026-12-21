import dream_test/matchers.{match_equal, require_match, should}
import dream_test/sandbox.{format_exit_reason}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import gleam/dynamic.{string}
import gleam/erlang/process.{Abnormal}

pub fn tests() -> TestSuite {
  describe("Exit reasons", [
    it("format_exit_reason shows an abnormal reason as Gleam text", fn() {
      // Act
      let actual_value =
        Abnormal(string("boom"))
        |> format_exit_reason

      // Assert
      actual_value
      |> should
      |> match_equal("\"boom\"")
      |> require_match("expected the quoted reason")
    }),
  ])
}
