import dream_test/matchers.{match_equal, require_match, should}
import dream_test/sandbox.{stop_and_wait}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import gleam/erlang/process.{is_alive, sleep_forever, spawn_unlinked}

pub fn tests() -> TestSuite {
  describe("kill_and_wait", [
    it("returns when the process is gone", fn() {
      // Arrange
      let pid = spawn_unlinked(sleep_forever)
      stop_and_wait(pid)

      // Act
      let actual_value = is_alive(pid)

      // Assert
      actual_value
      |> should
      |> match_equal(False)
      |> require_match("expected the process to be gone")
    }),
  ])
}
