import dream_test/context.{setup}
import dream_test/matchers.{match_equal, match_in_range, require_match, should}
import dream_test/process.{
  DeadlineReached, PollConfig, Ready, TimedOut, call_actor, decrement,
  default_poll_config, format_start_error, get_count, increment,
  quick_poll_config, run_until_ready, run_until_some, set_count, start_actor,
  start_counter, start_counter_with, unique_port,
} as _
import dream_test/runner.{new, run, silent}
import dream_test/types.{type AssertionResult, AssertionOk}
import dream_test/unit.{before_all, describe, it}
import dream_test/unit_context
import gleam/erlang/process.{
  type Down, type Pid, type Subject, Normal, new_selector, new_subject, receive,
  select_specific_monitor, selector_receive, send, subject_owner,
} as beam_process
import gleam/option.{None, Some}
import gleam/otp/actor.{type Next, InitExited, InitFailed, InitTimeout, continue}
import gleam/result

pub type Message {
  Add(String)
  GetAll(Subject(List(String)))
}

pub fn tests() {
  describe("dream_test/process", [
    it("a linked counter stops when its test ends", fn() {
      // Arrange
      // Each test starts a counter that links to its test process and
      // sends the counter process out. The tests pass, fail and crash.
      // When the run returns, each counter must stop.
      let counters = new_subject()

      // Act
      let actual_value =
        new([
          describe("linked", [
            it("passes", fn() {
              // Act
              let outcome = start_counter_then(counters, Ok(AssertionOk))

              // Assert
              outcome
            }),
            it("fails", fn() {
              // Act
              let outcome = start_counter_then(counters, Error("fails"))

              // Assert
              outcome
            }),
            it("crashes", fn() {
              // Act
              let outcome = start_counter_then_crash(counters)

              // Assert
              outcome
            }),
          ]),
        ])
        |> silent()
        |> run()
        |> fn(_report) {
          [
            receive_down(counters),
            receive_down(counters),
            receive_down(counters),
          ]
        }

      // Assert
      actual_value
      |> should
      |> match_equal([Ok(Nil), Ok(Nil), Ok(Nil)])
      |> require_match("each linked counter should stop with its test")
    }),

    it("a linked counter that a context setup starts stops after the run", fn() {
      // Arrange
      // The setup starts a counter that links to the setup process and
      // does not trap exits. The teardown leaves it alone. When the run
      // returns, the counter must stop with the setup process.
      let counters = new_subject()

      // Act
      let actual_value =
        new([
          unit_context.describe(
            "setup",
            setup(fn() { start_counter_in_setup(counters) }, leave_counter),
            [unit_context.it("passes", counter_context_passes)],
          ),
        ])
        |> silent()
        |> run()
        |> fn(_report) { receive_down(counters) }

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(Nil))
      |> require_match("the counter of the setup should stop after the run")
    }),

    it("a linked counter that before_all starts stops after the run", fn() {
      // Arrange
      let counters = new_subject()

      // Act
      let actual_value =
        new([
          describe("before_all", [
            before_all(fn() { start_counter_in_before_all(counters) }),
            it("passes", passes),
          ]),
        ])
        |> silent()
        |> run()
        |> fn(_report) { receive_down(counters) }

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(Nil))
      |> require_match("the counter of before_all should stop after the run")
    }),

    it("counter helpers work", fn() {
      // Arrange
      use counter <- result.try(
        start_counter() |> result.map_error(format_start_error),
      )

      // Act
      let actual_value = get_count(counter)

      // Assert
      actual_value
      |> should
      |> match_equal(0)
      |> require_match("start_counter should initialize to 0")
    }),

    it("counter increment/decrement/set_count work", fn() {
      // Arrange
      use counter <- result.try(
        start_counter_with(10) |> result.map_error(format_start_error),
      )
      increment(counter)
      increment(counter)
      decrement(counter)
      set_count(counter, 42)

      // Act
      let actual_value = get_count(counter)

      // Assert
      actual_value
      |> should
      |> match_equal(42)
      |> require_match("counter should end at 42")
    }),

    it("unique_port returns a value in the safe range", fn() {
      // Act
      let p = unique_port()

      // Assert
      p
      |> should
      |> match_in_range(10_000, 59_999)
      |> require_match("expected a port in the documented range")
    }),

    it("start_actor + call_actor work", fn() {
      // Arrange
      use todos <- result.try(
        start_actor([], handle_list_actor)
        |> result.map_error(format_start_error),
      )
      send(todos, Add("a"))
      send(todos, Add("b"))

      // Act
      let items = call_actor(todos, GetAll, 1000)

      // Assert
      items
      |> should
      |> match_equal(["b", "a"])
      |> require_match("actor should return items in LIFO order")
    }),

    it("default_poll_config and quick_poll_config have expected values", fn() {
      // Act
      let PollConfig(timeout_ms: t1, interval_ms: i1) = default_poll_config()
      let PollConfig(timeout_ms: t2, interval_ms: i2) = quick_poll_config()

      // Assert
      #(t1, i1, t2, i2)
      |> should
      |> match_equal(#(5000, 50, 1000, 10))
      |> require_match("expected the documented polling defaults")
    }),

    it("run_until_ready returns Ready(True) when the check succeeds", fn() {
      // Arrange
      let config = PollConfig(timeout_ms: 10, interval_ms: 1)

      // Act
      let actual_value = run_until_ready(config, fn() { True })

      // Assert
      actual_value
      |> should
      |> match_equal(Ready(True))
      |> require_match("expected the polling check to succeed")
    }),

    it("run_until_ready times out with an interval of 0", fn() {
      // Act
      let actual_value =
        run_until_ready(PollConfig(timeout_ms: 20, interval_ms: 0), fn() {
          False
        })

      // Assert
      actual_value
      |> should
      |> match_equal(TimedOut)
      |> require_match("expected TimedOut with interval_ms: 0")
    }),

    it("run_until_some times out with an interval of 0", fn() {
      // Act
      let actual_value =
        run_until_some(PollConfig(timeout_ms: 20, interval_ms: 0), fn() {
          Error("busy")
        })

      // Assert
      actual_value
      |> should
      |> match_equal(Error(DeadlineReached(Some("busy"))))
      |> require_match("expected the last error with interval_ms: 0")
    }),

    it("run_until_ready does not call the check with a timeout of 0", fn() {
      // Act
      let actual_value =
        run_until_ready(PollConfig(timeout_ms: 0, interval_ms: 10), fn() {
          True
        })

      // Assert
      actual_value
      |> should
      |> match_equal(TimedOut)
      |> require_match("expected TimedOut before any check")
    }),

    it("run_until_ready returns TimedOut when the check never succeeds", fn() {
      // Arrange
      let config = PollConfig(timeout_ms: 2, interval_ms: 1)

      // Act
      let actual_value = run_until_ready(config, fn() { False })

      // Assert
      actual_value
      |> should
      |> match_equal(TimedOut)
      |> require_match("expected the polling check to time out")
    }),

    it("reports actor startup errors with the underlying reason", fn() {
      // Act
      let errors = [
        format_start_error(InitTimeout),
        format_start_error(InitFailed("offline")),
        format_start_error(InitExited(Normal)),
      ]
      // Assert
      errors
      |> should
      |> match_equal([
        "Actor initialization timed out",
        "Actor initialization failed: offline",
        "Actor initialization exited: normal",
      ])
      |> require_match("each startup error should explain its cause")
    }),
    it("does not poll when the deadline has already passed", fn() {
      // Act
      let actual = run_until_some(PollConfig(0, 1), fn() { Ok(1) })
      // Assert
      actual
      |> should
      |> match_equal(Error(DeadlineReached(None)))
      |> require_match("there was no failed check")
    }),
    it("run_until_some returns Ok(value) when the check returns Ok", fn() {
      // Arrange
      let config = PollConfig(timeout_ms: 10, interval_ms: 1)

      // Act
      let actual_value = run_until_some(config, fn() { Ok(123) })

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(123))
      |> require_match("expected the first successful value")
    }),

    it(
      "run_until_some returns the last failure when the check never returns Ok",
      fn() {
        // Arrange
        let config = PollConfig(timeout_ms: 2, interval_ms: 1)

        // Act
        let actual_value = run_until_some(config, fn() { Error(Nil) })

        // Assert
        actual_value
        |> should
        |> match_equal(Error(DeadlineReached(Some(Nil))))
        |> require_match("expected the last failed check")
      },
    ),
  ])
}

fn handle_list_actor(
  state: List(String),
  message: Message,
) -> Next(List(String), Message) {
  case message {
    Add(item) -> continue([item, ..state])
    GetAll(reply) -> {
      send(reply, state)
      continue(state)
    }
  }
}

fn start_counter_then(
  counters: Subject(Pid),
  result: Result(AssertionResult, String),
) -> Result(AssertionResult, String) {
  use counter <- result.try(
    start_counter() |> result.map_error(format_start_error),
  )
  let assert Ok(pid) = subject_owner(counter)
  send(counters, pid)
  result
}

fn start_counter_then_crash(
  counters: Subject(Pid),
) -> Result(AssertionResult, String) {
  let _ = start_counter_then(counters, Ok(AssertionOk))
  panic as "crashes"
}

/// Take the next counter process, and wait until it has stopped. Gives an
/// error when it does not stop.
fn receive_down(counters: Subject(Pid)) -> Result(Nil, String) {
  case receive(counters, 60_000) {
    Ok(pid) -> wait_for_down(pid)
    Error(Nil) -> Error("no counter")
  }
}

fn wait_for_down(pid: Pid) -> Result(Nil, String) {
  let monitor = beam_process.monitor(pid)
  new_selector()
  |> select_specific_monitor(monitor, ignore_down)
  |> selector_receive(60_000)
  |> result.replace_error("the counter is still alive")
}

fn ignore_down(_down: Down) -> Nil {
  Nil
}

fn start_counter_in_setup(counters: Subject(Pid)) -> Result(Pid, String) {
  use counter <- result.try(
    start_counter() |> result.map_error(format_start_error),
  )
  let assert Ok(pid) = subject_owner(counter)
  send(counters, pid)
  Ok(pid)
}

fn leave_counter(_counter: Pid) -> Result(Nil, String) {
  Ok(Nil)
}

fn counter_context_passes(_counter: Pid) -> Result(AssertionResult, String) {
  // Act
  let outcome = AssertionOk

  // Assert
  Ok(outcome)
}

fn start_counter_in_before_all(counters: Subject(Pid)) -> Result(Nil, String) {
  start_counter_in_setup(counters)
  |> result.replace(Nil)
}

fn passes() -> Result(AssertionResult, String) {
  // Act
  let outcome = AssertionOk

  // Assert
  Ok(outcome)
}
