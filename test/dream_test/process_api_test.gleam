import dream_test/context.{setup}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/process.{
  PollConfig, Ready, TimedOut, await_ready, await_some, call_actor, decrement,
  default_poll_config, get_count, increment, quick_poll_config, set_count,
  start_actor, start_counter, start_counter_with, unique_port,
} as _
import dream_test/runner.{new, run, silent}
import dream_test/types.{
  type AssertionResult, AssertionFailed, AssertionFailure, AssertionOk,
}
import dream_test/unit.{before_all, describe, it}
import dream_test/unit_context
import gleam/erlang/process.{
  type Down, type Pid, type Subject, new_selector, new_subject, receive,
  select_specific_monitor, selector_receive, send, subject_owner,
} as beam_process
import gleam/int.{to_string}
import gleam/option.{None}
import gleam/otp/actor.{type Next, continue}
import gleam/result

pub type Msg {
  Add(String)
  GetAll(Subject(List(String)))
}

pub fn tests() {
  describe("dream_test/process", [
    it("a linked counter stops when its test ends", fn() {
      // Each test starts a counter that links to its test process and
      // sends the counter process out. The tests pass, fail and crash.
      // When the run returns, each counter must stop.
      let counters = new_subject()
      new([
        describe("linked", [
          it("passes", fn() { start_counter_then(counters, Ok(AssertionOk)) }),
          it("fails", fn() { start_counter_then(counters, Error("fails")) }),
          it("crashes", fn() { start_counter_then_crash(counters) }),
        ]),
      ])
      |> silent()
      |> run()
      |> fn(_report) {
        [receive_down(counters), receive_down(counters), receive_down(counters)]
      }
      |> should
      |> be_equal([Ok(Nil), Ok(Nil), Ok(Nil)])
      |> or_fail_with("each linked counter should stop with its test")
    }),

    it("a linked counter that a context setup starts stops after the run", fn() {
      // The setup starts a counter that links to the setup process and
      // does not trap exits. The teardown leaves it alone. When the run
      // returns, the counter must stop with the setup process.
      let counters = new_subject()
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
      |> should
      |> be_equal(Ok(Nil))
      |> or_fail_with("the counter of the setup should stop after the run")
    }),

    it("a linked counter that before_all starts stops after the run", fn() {
      let counters = new_subject()
      new([
        describe("before_all", [
          before_all(fn() { start_counter_in_before_all(counters) }),
          it("passes", passes),
        ]),
      ])
      |> silent()
      |> run()
      |> fn(_report) { receive_down(counters) }
      |> should
      |> be_equal(Ok(Nil))
      |> or_fail_with("the counter of before_all should stop after the run")
    }),

    it("counter helpers work", fn() {
      let counter = start_counter()

      get_count(counter)
      |> should
      |> be_equal(0)
      |> or_fail_with("start_counter should initialize to 0")
    }),

    it("counter increment/decrement/set_count work", fn() {
      let counter = start_counter_with(10)
      increment(counter)
      increment(counter)
      decrement(counter)
      set_count(counter, 42)

      get_count(counter)
      |> should
      |> be_equal(42)
      |> or_fail_with("counter should end at 42")
    }),

    it("unique_port returns a value in the safe range", fn() {
      let p = unique_port()
      case p >= 10_000 && p < 60_000 {
        True -> Ok(AssertionOk)
        False ->
          Ok(
            AssertionFailed(AssertionFailure(
              operator: "unique_port",
              message: "expected port in [10000, 60000), got " <> to_string(p),
              payload: None,
            )),
          )
      }
    }),

    it("start_actor + call_actor work", fn() {
      let todos = start_actor([], handle_list_actor)
      send(todos, Add("a"))
      send(todos, Add("b"))

      let items = call_actor(todos, GetAll, 1000)

      items
      |> should
      |> be_equal(["b", "a"])
      |> or_fail_with("actor should return items in LIFO order")
    }),

    it("default_poll_config and quick_poll_config have expected values", fn() {
      let PollConfig(timeout_ms: t1, interval_ms: i1) = default_poll_config()
      let PollConfig(timeout_ms: t2, interval_ms: i2) = quick_poll_config()

      case t1 == 5000 && i1 == 50 && t2 == 1000 && i2 == 10 {
        True -> Ok(AssertionOk)
        False ->
          Ok(
            AssertionFailed(AssertionFailure(
              operator: "poll_config",
              message: "unexpected PollConfig values",
              payload: None,
            )),
          )
      }
    }),

    it("await_ready returns Ready(True) when the check succeeds", fn() {
      let config = PollConfig(timeout_ms: 10, interval_ms: 1)
      case await_ready(config, fn() { True }) {
        Ready(True) -> Ok(AssertionOk)
        _ ->
          Ok(
            AssertionFailed(AssertionFailure(
              operator: "await_ready",
              message: "expected Ready(True)",
              payload: None,
            )),
          )
      }
    }),

    it("await_ready times out with an interval of 0", fn() {
      await_ready(PollConfig(timeout_ms: 20, interval_ms: 0), fn() { False })
      |> should
      |> be_equal(TimedOut)
      |> or_fail_with("expected TimedOut with interval_ms: 0")
    }),

    it("await_some times out with an interval of 0", fn() {
      await_some(PollConfig(timeout_ms: 20, interval_ms: 0), fn() { Error(Nil) })
      |> should
      |> be_equal(TimedOut)
      |> or_fail_with("expected TimedOut with interval_ms: 0")
    }),

    it("await_ready does not call the check with a timeout of 0", fn() {
      await_ready(PollConfig(timeout_ms: 0, interval_ms: 10), fn() { True })
      |> should
      |> be_equal(TimedOut)
      |> or_fail_with("expected TimedOut before any check")
    }),

    it("await_ready returns TimedOut when the check never succeeds", fn() {
      let config = PollConfig(timeout_ms: 2, interval_ms: 1)
      case await_ready(config, fn() { False }) {
        TimedOut -> Ok(AssertionOk)
        _ ->
          Ok(
            AssertionFailed(AssertionFailure(
              operator: "await_ready",
              message: "expected TimedOut",
              payload: None,
            )),
          )
      }
    }),

    it("await_some returns Ready(value) when the check returns Ok", fn() {
      let config = PollConfig(timeout_ms: 10, interval_ms: 1)
      case await_some(config, fn() { Ok(123) }) {
        Ready(123) -> Ok(AssertionOk)
        _ ->
          Ok(
            AssertionFailed(AssertionFailure(
              operator: "await_some",
              message: "expected Ready(123)",
              payload: None,
            )),
          )
      }
    }),

    it("await_some returns TimedOut when the check never returns Ok", fn() {
      let config = PollConfig(timeout_ms: 2, interval_ms: 1)
      case await_some(config, fn() { Error(Nil) }) {
        TimedOut -> Ok(AssertionOk)
        _ ->
          Ok(
            AssertionFailed(AssertionFailure(
              operator: "await_some",
              message: "expected TimedOut",
              payload: None,
            )),
          )
      }
    }),
  ])
}

fn handle_list_actor(state: List(String), msg: Msg) -> Next(List(String), Msg) {
  case msg {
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
  let counter = start_counter()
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
  let counter = start_counter()
  let assert Ok(pid) = subject_owner(counter)
  send(counters, pid)
  Ok(pid)
}

fn leave_counter(_counter: Pid) -> Result(Nil, String) {
  Ok(Nil)
}

fn counter_context_passes(_counter: Pid) -> Result(AssertionResult, String) {
  Ok(AssertionOk)
}

fn start_counter_in_before_all(counters: Subject(Pid)) -> Result(Nil, String) {
  start_counter_in_setup(counters)
  |> result.replace(Nil)
}

fn passes() -> Result(AssertionResult, String) {
  Ok(AssertionOk)
}
