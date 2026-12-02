import dream_test/internal/sandbox.{kill_and_wait}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import gleam/erlang/process.{is_alive, sleep_forever, spawn_unlinked}

pub fn tests() -> TestSuite {
  describe("kill_and_wait", [
    it("returns when the process is gone", fn() {
      let pid = spawn_unlinked(sleep_forever)
      kill_and_wait(pid)

      is_alive(pid)
      |> should
      |> be_equal(False)
      |> or_fail_with("expected the process to be gone")
    }),
  ])
}
