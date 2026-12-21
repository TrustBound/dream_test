//// Black-box tests of setup processes: `sandbox.run_in_setup_process`,
//// `sandbox.check_setup_process` and `sandbox.stop_setup_process`.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/sandbox.{
  type SetupProcess, type SetupProcessResult, SandboxCompleted, SandboxConfig,
  SandboxCrashed, SetupProcessCaught, SetupProcessExited, SetupProcessLost,
  SetupProcessReturned, SetupProcessTimedOut, format_sandbox_error,
  run_in_setup_process, run_isolated, stop_setup_process, validate_setup_process,
}
import dream_test/unit.{describe, it}
import gleam/erlang/atom.{type Atom, create}
import gleam/erlang/process.{
  type Name, type Pid, type Subject, is_alive, kill, new_name, new_subject,
  receive, self, send, sleep_forever, spawn,
}
import gleam/option.{None, Some}
import gleam/result

/// What an `SetupProcessResult` says, with the setup process stopped.
type Summary(output) {
  Returned(value: output)
  Caught(reason: String)
  TimedOut
  Exited(reason: String)
  Lost(reason: String)
}

/// The name of a process that `start_linked_crash` starts. It gets no
/// Gleam messages: `crash_setup_process` talks to it.
type Crash

pub fn tests() {
  describe("sandbox setup processes", [
    it("a new setup process runs the function and returns its value", fn() {
      // Act
      let actual_value =
        run_in_setup_process(None, 1000, double, 21)
        |> summary

      // Assert
      actual_value
      |> should
      |> match_equal(Returned(42))
      |> require_match("expected the value of the function")
    }),

    it(
      "a setup process catches a crash and stays alive for the next function",
      fn() {
        // Act
        let actual_value = run_after_crash()

        // Assert
        actual_value
        |> should
        |> match_equal(#("error:boom", Returned(42)))
        |> require_match("expected the crash and then the value")
      },
    ),

    it("a setup process that does not answer in time times out", fn() {
      // Act
      let actual_value =
        run_in_setup_process(None, 20, block_forever, 1000)
        |> summary

      // Assert
      actual_value
      |> should
      |> match_equal(TimedOut)
      |> require_match("expected SetupProcessTimedOut")
    }),

    it(
      "a setup process that timed out has exited when run_in_setup_process returns",
      fn() {
        // Arrange
        // The first call starts a setup process and sends its pid. The
        // second call runs a function that never returns in that setup
        // process, so it times out whether or not the function started
        // within 20ms. Either way the setup process must be gone.
        let pids = new_subject()
        let result =
          run_in_setup_process(None, 5000, send_self, pids)
          |> time_out_in_same_process(pids)

        // Act
        let actual_value = #(summary(result), sent_process_is_alive(pids))

        // Assert
        actual_value
        |> should
        |> match_equal(#(TimedOut, Ok(False)))
        |> require_match(
          "expected the setup process to be gone after SetupProcessTimedOut",
        )
      },
    ),

    it(
      "a setup process that is busy with another call times out before it starts",
      fn() {
        // Arrange
        // Another process makes the setup process run a function that never returns.
        // A call from this process then cannot start, so it times out, and
        // the other call sees the setup process killed.
        let running = new_subject()
        let results = new_subject()

        // Act
        let actual_value = run_while_busy(running, results)

        // Assert
        actual_value
        |> should
        |> match_equal(#(TimedOut, Ok(Exited("killed"))))
        |> require_match("expected a time-out, and the other call to see it")
      },
    ),

    it("a setup process that is killed during the function exits", fn() {
      // Act
      let actual_value =
        run_in_setup_process(None, 1000, kill_self, Nil)
        |> summary

      // Assert
      actual_value
      |> should
      |> match_equal(Exited("killed"))
      |> require_match("expected SetupProcessExited(\"killed\")")
    }),

    it("a table that one function makes lives for the next function", fn() {
      // Arrange
      let name = create("dream_test_setup_process_table")

      // Act
      let actual_value = run_with_table(name)

      // Assert
      actual_value
      |> should
      |> match_equal(Returned(True))
      |> require_match("expected the table to exist in the second function")
    }),

    it("a table of a setup process is gone after stop_setup_process", fn() {
      // Arrange
      let name = create("dream_test_stopped_setup_process_table")

      // Act
      let actual_value = stop_table_owner(name)

      // Assert
      actual_value
      |> should
      |> match_equal(False)
      |> require_match("expected the table to be gone")
    }),

    it("validate_setup_process gives back a setup process that is alive", fn() {
      // Act
      let actual_value = check_running_setup()

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(Nil))
      |> require_match("expected the setup process to be alive")
    }),

    it(
      "a setup process that stopped before the function gives SetupProcessLost",
      fn() {
        // Arrange
        let crash = new_name("dream_test_crash")
        let ran = new_subject()

        // Act
        let actual_value = run_after_setup_exit(crash, ran)

        // Assert
        actual_value
        |> should
        |> match_equal(#(Lost("Boom"), Error(Nil)))
        |> require_match(
          "expected SetupProcessLost and a function that did not run",
        )
      },
    ),

    it(
      "a setup process that validate_setup_process saw stop gives SetupProcessLost on the next call",
      fn() {
        // Arrange
        let crash = new_name("dream_test_crash")

        // Act
        let actual_value = run_after_exit_check(crash)

        // Assert
        actual_value
        |> should
        |> match_equal(Lost("the process had already stopped"))
        |> require_match(
          "expected SetupProcessLost for a setup process that was checked",
        )
      },
    ),

    it(
      "stop_setup_process returns for a setup process that validate_setup_process saw stop",
      fn() {
        // Act
        let actual_value =
          run_isolated(
            SandboxConfig(timeout_ms: 60_000, show_crash_reports: False),
            check_then_stop_crashed_setup_process,
            new_name("dream_test_crash"),
          )

        // Assert
        actual_value
        |> should
        |> match_equal(SandboxCompleted(Error("Boom")))
        |> require_match(
          "expected stop_setup_process to return after check_setup_process",
        )
      },
    ),

    it(
      "validate_setup_process in another process sees a setup process that stopped",
      fn() {
        // Arrange
        let crash = new_name("dream_test_crash")

        // Act
        let actual_value = check_crashed_setup_externally(crash)

        // Assert
        actual_value
        |> should
        |> match_equal(
          SandboxCompleted(Error("the process had already stopped")),
        )
        |> require_match("expected the other process to see the stop")
      },
    ),

    it("stop_setup_process in another process stops the setup process", fn() {
      // Arrange
      let name = create("dream_test_other_process_stop_table")

      // Act
      let actual_value = stop_table_owner_externally(name)

      // Assert
      actual_value
      |> should
      |> match_equal(SandboxCompleted(False))
      |> require_match("expected the table of the setup process to be gone")
    }),

    it(
      "validate_setup_process gives the exit reason of a setup process that stopped",
      fn() {
        // Arrange
        let crash = new_name("dream_test_crash")

        // Act
        let actual_value = check_crashed_setup(crash)

        // Assert
        actual_value
        |> should
        |> match_equal(Error("Boom"))
        |> require_match("expected the exit reason of the setup process")
      },
    ),
  ])
}

fn summary(result: SetupProcessResult(input, output)) -> Summary(output) {
  case result {
    SetupProcessReturned(setup_process: setup_process, value: value) ->
      stop_with_summary(setup_process, Returned(value))
    SetupProcessCaught(setup_process: setup_process, reason: reason) ->
      stop_with_summary(setup_process, Caught(reason))
    SetupProcessTimedOut -> TimedOut
    SetupProcessExited(reason: reason) -> Exited(reason)
    SetupProcessLost(reason: reason) -> Lost(reason)
  }
}

fn check_then_stop(
  setup_process: SetupProcess(input, output),
) -> Result(Nil, String) {
  case
    validate_setup_process(setup_process)
    |> result.map_error(format_sandbox_error)
  {
    Ok(alive) -> {
      stop_setup_process(alive)
      Ok(Nil)
    }
    Error(reason) -> Error(reason)
  }
}

/// Start a setup process, make it stop, then check it and stop it. Gives the
/// result of the check.
fn check_then_stop_crashed_setup_process(
  crash: Name(Crash),
) -> Result(Nil, String) {
  case run_in_setup_process(None, 1000, start_linked_crash, crash) {
    SetupProcessReturned(setup_process: setup_process, value: _) -> {
      crash_setup_process(crash)
      let checked = check_then_stop(setup_process)
      stop_setup_process(setup_process)
      checked
    }
    _other -> Error("did not start")
  }
}

fn stop_then_check_table(input: #(SetupProcess(Atom, Bool), Atom)) -> Bool {
  let #(setup_process, name) = input
  stop_setup_process(setup_process)
  table_exists(name)
}

fn double(number: Int) -> Int {
  number * 2
}

/// Crash for 0, else double.
fn crash_or_double(number: Int) -> Int {
  case number {
    0 -> erlang_error(create("boom"))
    _ -> number * 2
  }
}

/// Never return, so the setup process can only time out.
fn block_forever(number: Int) -> Int {
  sleep_forever()
  number * 2
}

/// Run a function in the setup process that says it is running and never returns,
/// then send what the call gave.
fn block_in_other_process(
  setup_process: SetupProcess(Subject(Nil), Int),
  running: Subject(Nil),
  other: Subject(Summary(Int)),
) -> Nil {
  run_in_setup_process(
    Some(setup_process),
    60_000,
    say_running_then_block,
    running,
  )
  |> summary
  |> send(other, _)
}

fn give_one(_running: Subject(Nil)) -> Int {
  1
}

fn say_running_then_block(running: Subject(Nil)) -> Int {
  send(running, Nil)
  sleep_forever()
  0
}

/// Whether the setup process that sent its pid to `pids` first is alive.
/// `Error(Nil)` when no process sent its pid.
fn sent_process_is_alive(pids: Subject(Pid)) -> Result(Bool, Nil) {
  receive(pids, 0)
  |> result.map(is_alive)
}

/// Run a function that never returns in the setup process of `first`.
fn time_out_in_same_process(
  first: SetupProcessResult(Subject(Pid), Nil),
  pids: Subject(Pid),
) -> SetupProcessResult(Subject(Pid), Nil) {
  case first {
    SetupProcessReturned(setup_process: setup_process, value: Nil) ->
      run_in_setup_process(Some(setup_process), 20, send_self_then_block, pids)
    other -> other
  }
}

/// Send the pid of the setup process.
fn send_self(pids: Subject(Pid)) -> Nil {
  send(pids, self())
}

/// Send the pid of the setup process, then never return.
fn send_self_then_block(pids: Subject(Pid)) -> Nil {
  send(pids, self())
  sleep_forever()
}

fn kill_self(_input: Nil) -> Nil {
  kill(self())
}

/// Make a named table. Gives `True`, so it has the type of `table_exists`.
fn make_table(name: Atom) -> Bool {
  new_named_table(name)
  True
}

@external(erlang, "erlang", "error")
fn erlang_error(reason: Atom) -> a

@external(erlang, "dream_test_hook_resource_test_ffi", "new_named_table")
fn new_named_table(name: Atom) -> Nil

@external(erlang, "dream_test_hook_resource_test_ffi", "table_exists")
fn table_exists(name: Atom) -> Bool

/// Start a process that links to the caller and waits under `name`.
@external(erlang, "dream_test_hook_resource_test_ffi", "start_linked_crash")
fn start_linked_crash(name: Name(Crash)) -> Nil

/// Make the process under `name` exit with reason `boom`, then wait until
/// the setup process that started it has exited.
@external(erlang, "dream_test_hook_resource_test_ffi", "crash_setup_process")
fn crash_setup_process(name: Name(Crash)) -> Nil

fn run_after_crash() {
  case run_in_setup_process(None, 1000, crash_or_double, 0) {
    SetupProcessCaught(setup_process: setup_process, reason: reason) -> #(
      reason,
      summary(run_in_setup_process(
        Some(setup_process),
        1000,
        crash_or_double,
        21,
      )),
    )
    other -> #("not caught", summary(other))
  }
}

fn run_while_busy(running, results) {
  case run_in_setup_process(None, 1000, give_one, running) {
    SetupProcessReturned(setup_process: setup_process, value: _) -> {
      spawn(fn() { block_in_other_process(setup_process, running, results) })
      let _ = receive(running, 60_000)
      #(
        summary(run_in_setup_process(Some(setup_process), 20, give_one, running)),
        receive(results, 60_000),
      )
    }
    other -> #(summary(other), Error(Nil))
  }
}

fn run_with_table(name: Atom) {
  case run_in_setup_process(None, 1000, make_table, name) {
    SetupProcessReturned(setup_process: setup_process, value: _) ->
      summary(run_in_setup_process(
        Some(setup_process),
        1000,
        table_exists,
        name,
      ))
    other -> summary(other)
  }
}

fn stop_table_owner(name: Atom) {
  case run_in_setup_process(None, 1000, make_table, name) {
    SetupProcessReturned(setup_process: setup_process, value: _) -> {
      stop_setup_process(setup_process)
      table_exists(name)
    }
    _other -> True
  }
}

fn check_running_setup() {
  case run_in_setup_process(None, 1000, double, 21) {
    SetupProcessReturned(setup_process: setup_process, value: _) ->
      check_then_stop(setup_process)
    _other -> Error("did not start")
  }
}

fn run_after_setup_exit(crash, ran) {
  case run_in_setup_process(None, 1000, start_linked_crash, crash) {
    SetupProcessReturned(setup_process: setup_process, value: _) -> {
      crash_setup_process(crash)
      #(
        summary(run_in_setup_process(
          Some(setup_process),
          1000,
          fn(_crash) { send(ran, "ran") },
          crash,
        )),
        receive(ran, 0),
      )
    }
    other -> #(summary(other), Error(Nil))
  }
}

fn run_after_exit_check(crash) {
  case run_in_setup_process(None, 1000, start_linked_crash, crash) {
    SetupProcessReturned(setup_process: setup_process, value: _) -> {
      crash_setup_process(crash)
      let _checked = validate_setup_process(setup_process)
      summary(run_in_setup_process(
        Some(setup_process),
        60_000,
        start_linked_crash,
        crash,
      ))
    }
    other -> summary(other)
  }
}

fn check_crashed_setup_externally(crash) {
  case run_in_setup_process(None, 1000, start_linked_crash, crash) {
    SetupProcessReturned(setup_process: setup_process, value: _) -> {
      crash_setup_process(crash)
      run_isolated(
        SandboxConfig(timeout_ms: 60_000, show_crash_reports: False),
        check_then_stop,
        setup_process,
      )
    }
    _other -> SandboxCrashed("did not start")
  }
}

fn stop_table_owner_externally(name: Atom) {
  case run_in_setup_process(None, 1000, make_table, name) {
    SetupProcessReturned(setup_process: setup_process, value: _) ->
      run_isolated(
        SandboxConfig(timeout_ms: 60_000, show_crash_reports: False),
        stop_then_check_table,
        #(setup_process, name),
      )
    _other -> SandboxCrashed("did not start")
  }
}

fn check_crashed_setup(crash) {
  case run_in_setup_process(None, 1000, start_linked_crash, crash) {
    SetupProcessReturned(setup_process: setup_process, value: _) -> {
      crash_setup_process(crash)
      check_then_stop(setup_process)
    }
    _other -> Error("did not start")
  }
}

fn stop_with_summary(
  setup_process: SetupProcess(input, output),
  value: Summary(output),
) -> Summary(output) {
  stop_setup_process(setup_process)
  value
}
