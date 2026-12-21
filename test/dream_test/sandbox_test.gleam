import dream_test/matchers.{match_equal, require_match, should}
import dream_test/sandbox.{
  SandboxCompleted, SandboxConfig, SandboxCrashed, SandboxTimedOut,
  default_config, format_exit_reason, format_sandbox_error, run_catching,
  run_isolated, set_crash_reports, stop_and_wait,
}
import dream_test/types.{
  type AssertionResult, AssertionFailed, AssertionFailure, AssertionOk,
}
import dream_test/unit.{describe, it}
import gleam/dynamic
import gleam/erlang/atom.{type Atom, create, to_dynamic}
import gleam/erlang/process.{
  type Pid, type Subject, Abnormal, Killed, Normal, is_alive, kill, new_subject,
  receive, self, send, send_abnormal_exit, send_exit, sleep, sleep_forever,
  spawn_unlinked,
}
import gleam/option.{None}
import gleam/result
import gleam/string.{inspect}

pub fn tests() {
  describe("dream_test/sandbox", [
    it("kill_and_wait returns when the process is gone", fn() {
      // Arrange
      let table = create("dream_test_kill_and_wait_table")
      let ready = new_subject()
      let pid = spawn_unlinked(fn() { hold_table(table, ready) })
      let _ = receive(ready, 60_000)
      stop_and_wait(pid)

      // Act
      let actual_value = #(is_alive(pid), table_exists(table))

      // Assert
      actual_value
      |> should
      |> match_equal(#(False, False))
      |> require_match("expected the process and its table to be gone")
    }),
    it("kill_and_wait returns for a process that is gone already", fn() {
      // Arrange
      let pid = spawn_unlinked(fn() { Nil })
      stop_and_wait(pid)
      stop_and_wait(pid)

      // Act
      let actual_value = is_alive(pid)

      // Assert
      actual_value
      |> should
      |> match_equal(False)
      |> require_match("expected the process to be gone")
    }),
    it("returns SandboxCompleted on success", fn() {
      // Arrange
      let config = SandboxConfig(timeout_ms: 100, show_crash_reports: False)

      // Act
      let actual_value = run_isolated(config, fn(_input) { AssertionOk }, Nil)

      // Assert
      assert_sandbox_completed(actual_value)
    }),

    it("returns SandboxTimedOut on timeout", fn() {
      // Arrange
      let config = SandboxConfig(timeout_ms: 5, show_crash_reports: False)

      // Act
      let actual_value = run_isolated(config, block_forever, Nil)

      // Assert
      case actual_value {
        SandboxTimedOut -> Ok(AssertionOk)
        other ->
          Ok(
            AssertionFailed(AssertionFailure(
              operator: "sandbox",
              message: "expected timeout, got: " <> inspect(other),
              payload: None,
            )),
          )
      }
    }),

    it("reports a quiet worker that an exit signal stops as crashed", fn() {
      // Arrange
      let config = SandboxConfig(timeout_ms: 1000, show_crash_reports: False)

      // Act
      let actual_value = run_isolated(config, kill_self, Nil)

      // Assert
      actual_value
      |> should
      |> match_equal(SandboxCrashed("killed"))
      |> require_match(
        "an exit signal should give SandboxCrashed, not a timeout",
      )
    }),

    it("does not take the down message of an earlier worker", fn() {
      // Arrange
      let config = SandboxConfig(timeout_ms: 1000, show_crash_reports: True)
      let _ = run_isolated(config, double, 1)
      sleep(10)

      // Act
      let actual_value = run_isolated(config, double, 2)

      // Assert
      actual_value
      |> should
      |> match_equal(SandboxCompleted(4))
      |> require_match("the second run should complete")
    }),

    it("default_config waits 5 seconds and hides crash reports", fn() {
      // Act
      let actual_value = default_config()

      // Assert
      actual_value
      |> should
      |> match_equal(SandboxConfig(timeout_ms: 5000, show_crash_reports: False))
      |> require_match("default_config should be 5000ms, quiet")
    }),

    it("with_crash_reports turns crash reports on", fn() {
      // Act
      let actual_value = set_crash_reports(default_config())

      // Assert
      actual_value
      |> should
      |> match_equal(SandboxConfig(timeout_ms: 5000, show_crash_reports: True))
      |> require_match("with_crash_reports should set show_crash_reports")
    }),

    it("reports a quiet crash with its class and reason", fn() {
      // Arrange
      let config = SandboxConfig(timeout_ms: 1000, show_crash_reports: False)

      // Act
      let actual_value = run_isolated(config, erlang_error, create("boom"))

      // Assert
      actual_value
      |> should
      |> match_equal(SandboxCrashed("error:boom"))
      |> require_match("a quiet crash should give error:boom")
    }),

    it("reports an abnormal exit with crash reports on", fn() {
      // Arrange
      let config = SandboxConfig(timeout_ms: 1000, show_crash_reports: True)

      // Act
      let actual_value = run_isolated(config, exit_abnormally, "boom")

      // Assert
      actual_value
      |> should
      |> match_equal(SandboxCrashed("\"boom\""))
      |> require_match("an abnormal exit should give its reason")
    }),

    it("reports a normal exit before a result as crashed", fn() {
      // Arrange
      let config = SandboxConfig(timeout_ms: 1000, show_crash_reports: True)

      // Act
      let actual_value = run_isolated(config, exit_normally, Nil)

      // Assert
      actual_value
      |> should
      |> match_equal(SandboxCrashed("normal"))
      |> require_match("a normal exit before a result should give normal")
    }),

    it("passes its input to the function with crash reports off", fn() {
      // Arrange
      let config = SandboxConfig(timeout_ms: 1000, show_crash_reports: False)

      // Act
      let actual_value = run_isolated(config: config, run: double, input: 21)

      // Assert
      actual_value
      |> should
      |> match_equal(SandboxCompleted(42))
      |> require_match("the function should get the input 21")
    }),

    it("passes its input to the function with crash reports on", fn() {
      // Arrange
      let config = SandboxConfig(timeout_ms: 1000, show_crash_reports: True)

      // Act
      let actual_value = run_isolated(config: config, run: double, input: 4)

      // Assert
      actual_value
      |> should
      |> match_equal(SandboxCompleted(8))
      |> require_match("the function should get the input 4")
    }),

    it("format_exit_reason shows noproc in plain words", fn() {
      // Act
      let actual_value =
        Abnormal(to_dynamic(create("noproc")))
        |> format_exit_reason

      // Assert
      actual_value
      |> should
      |> match_equal("the process had already stopped")
      |> require_match("noproc should be plain text")
    }),
    it("format_exit_reason shows a normal exit as normal", fn() {
      // Act
      let actual_value =
        Normal
        |> format_exit_reason

      // Assert
      actual_value
      |> should
      |> match_equal("normal")
      |> require_match("a normal exit should give normal")
    }),

    it("format_exit_reason shows a killed process as killed", fn() {
      // Act
      let actual_value =
        Killed
        |> format_exit_reason

      // Assert
      actual_value
      |> should
      |> match_equal("killed")
      |> require_match("a killed process should give killed")
    }),

    it("format_exit_reason shows an abnormal reason as Gleam text", fn() {
      // Act
      let actual_value =
        Abnormal(dynamic.string("boom"))
        |> format_exit_reason

      // Assert
      actual_value
      |> should
      |> match_equal("\"boom\"")
      |> require_match("an abnormal exit should give the quoted reason")
    }),

    it("run_catching returns the value of a function that returns", fn() {
      // Act
      let actual_value = run_catching(double, 61)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(122))
      |> require_match("run_catching should return Ok(122)")
    }),

    it("run_catching returns the crash of a function that crashes", fn() {
      // Act
      let actual_value = run_catching(erlang_error, create("boom"))

      // Assert
      actual_value
      |> result.map_error(format_sandbox_error)
      |> should
      |> match_equal(Error("error:boom"))
      |> require_match("run_catching should return the crash reason")
    }),

    it("run_catching runs the function in the calling process", fn() {
      // Act
      let actual_value = run_catching(own_pid, Nil)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(self()))
      |> require_match("run_catching should not start a process")
    }),
  ])
}

/// Never return, so the sandbox can only time out.
fn block_forever(_input: Nil) -> AssertionResult {
  sleep_forever()
  AssertionOk
}

fn kill_self(_input: Nil) -> Nil {
  kill(self())
  sleep(5000)
}

fn exit_abnormally(reason: String) -> Nil {
  send_abnormal_exit(self(), reason)
  sleep(5000)
}

fn exit_normally(_input: Nil) -> Nil {
  send_exit(self())
  sleep(5000)
}

fn double(number: Int) -> Int {
  number * 2
}

@external(erlang, "erlang", "error")
fn erlang_error(reason: Atom) -> Nil

fn own_pid(_input: Nil) -> Pid {
  self()
}

/// Make a named table, say that it is ready, then wait forever.
fn hold_table(name: Atom, ready: Subject(Nil)) -> Nil {
  let _table = new_named_table(name)
  send(ready, Nil)
  sleep_forever()
}

@external(erlang, "dream_test_hook_resource_test_ffi", "new_named_table")
fn new_named_table(name: Atom) -> Nil

@external(erlang, "dream_test_hook_resource_test_ffi", "table_exists")
fn table_exists(name: Atom) -> Bool

fn assert_sandbox_completed(actual_value) {
  case actual_value {
    SandboxCompleted(result) ->
      result
      |> should
      |> match_equal(AssertionOk)
      |> require_match("should return AssertionOk")
    other ->
      Ok(
        AssertionFailed(AssertionFailure(
          operator: "sandbox",
          message: "unexpected: " <> inspect(other),
          payload: None,
        )),
      )
  }
}
