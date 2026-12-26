//// Inject a Clock into code that measures elapsed time or sends delayed
//// messages. Production uses Erlang monotonic time. In tests, keep the
//// Frozen handle and pass only its Clock to the worker.
////
//// Each frozen clock belongs to its creator. Keep that process alive while
//// using the clock. Its exit releases the queue and stops the clock process.
//// Calls wait for the clock to reply and exit if it dies.
////
//// To synchronize, supply a fresh registration subject, start the worker,
//// receive the registration and check its caller before advancing. Messages
//// remain in the mailbox even if registration precedes the receive. A
//// registration records an event. Use get_timers to check current state.

import dream_errors.{Invalid}
import dream_test/timing.{now_ms}
import gleam/erlang/process.{
  type Pid, type Subject, Cancelled, TimerNotFound, cancel_timer,
}
import gleam/option.{type Option}
import gleam/result.{map_error}

/// The time source passed to application code.
pub opaque type Clock {
  Real
  Virtual(Pid)
}

/// Test controls for a single frozen clock.
pub opaque type Frozen {
  Frozen(Pid)
}

/// A handle that cancels only the timer that created it.
pub opaque type Timer {
  Native(process.Timer)
  Simulated(Pid, #(Int, Int))
}

/// One timer request. The subject determines the message type.
pub type Request(message) {
  /// Send the message to the subject after the given number of milliseconds.
  Request(subject: Subject(message), delay_ms: Int, message: message)
}

/// A successful registration, without the message payload.
pub type Registration {
  /// The caller scheduled the timer. It can differ from the recipient.
  Registration(timer: Timer, caller: Pid, delay_ms: Int, deadline_ms: Int)
}

/// Use Erlang monotonic time and native timers without a clock process.
///
/// ### Read real monotonic time <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/clock/create_real.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/clock.{create_real, get_time}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/unit.{describe, it}
///
/// pub fn tests() {
///   describe("clock.create_real", [
///     it("Read real monotonic time", fn() {
///       // Arrange
///       let source = create_real()
///       let before = get_time(source)
///       // Act
///       let observed = get_time(source) >= before
///       // Assert
///       observed
///       |> should
///       |> match_equal(True)
///       |> require_match("Read real monotonic time")
///     }),
///   ])
/// }
/// ```
pub fn create_real() -> Clock {
  Real
}

/// Freeze at the given millisecond reading. Supply Some(subject) for one
/// notification per registration or None when no observer is needed.
///
/// ### Start at a chosen instant <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/clock/start_frozen.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/clock.{get_clock, get_time, start_frozen}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/unit.{describe, it}
///
/// import gleam/option.{None}
///
/// pub fn tests() {
///   describe("clock.start_frozen", [
///     it("Start at a chosen instant", fn() {
///       // Arrange
///       let frozen = start_frozen(42, None)
///       // Act
///       let observed = get_time(get_clock(frozen))
///       // Assert
///       observed
///       |> should
///       |> match_equal(42)
///       |> require_match("Start at a chosen instant")
///     }),
///   ])
/// }
/// ```
pub fn start_frozen(
  at_ms at_ms: Int,
  observer observer: Option(Subject(Registration)),
) -> Frozen {
  Frozen(start_process(at_ms, observer))
}

/// Give a worker the time source while retaining the controls in the test.
///
/// ### Inject time into a worker <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/clock/get_clock.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/clock.{Request, add_time, get_clock, start_frozen, start_timer}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/unit.{describe, it}
/// import gleam/erlang/process.{new_subject, receive, receive_forever, spawn}
/// import gleam/option.{Some}
///
/// pub fn tests() {
///   describe("clock.get_clock", [
///     it("Inject time into a worker", fn() {
///       // Arrange
///       let events = new_subject()
///       let frozen = start_frozen(0, Some(events))
///       let source = get_clock(frozen)
///       let inbox = new_subject()
///       let worker =
///         spawn(fn() { start_timer(source, Request(inbox, 5, "ready")) })
///       let registration = receive_forever(events)
///       let assert True = registration.caller == worker
///       let assert Ok(_) = add_time(frozen, 5)
///       // Act
///       let observed = receive(inbox, 0)
///       // Assert
///       observed
///       |> should
///       |> match_equal(Ok("ready"))
///       |> require_match("Inject time into a worker")
///     }),
///   ])
/// }
/// ```
pub fn get_clock(frozen: Frozen) -> Clock {
  let Frozen(pid) = frozen
  Virtual(pid)
}

/// Read monotonic milliseconds. Only differences within a clock are meaningful.
///
/// ### Read a frozen clock <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/clock/get_time.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/clock.{add_time, get_clock, get_time, start_frozen}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/unit.{describe, it}
///
/// import gleam/option.{None}
///
/// pub fn tests() {
///   describe("clock.get_time", [
///     it("Read a frozen clock", fn() {
///       // Arrange
///       let frozen = start_frozen(10, None)
///       let source = get_clock(frozen)
///       let assert Ok(_) = add_time(frozen, 3)
///       // Act
///       let observed = get_time(source)
///       // Assert
///       observed
///       |> should
///       |> match_equal(13)
///       |> require_match("Read a frozen clock")
///     }),
///   ])
/// }
/// ```
pub fn get_time(clock: Clock) -> Int {
  case clock {
    Real -> now_ms()
    Virtual(pid) -> get_reading(pid)
  }
}

/// Register a timer. Both clocks reject negative delays and delays outside
/// the running Erlang VM's timer range. The error preserves the delay.
///
/// ### Send a delayed message <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/clock/start_timer.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/clock.{Request, add_time, get_clock, start_frozen, start_timer}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/unit.{describe, it}
/// import gleam/erlang/process.{new_subject, receive}
/// import gleam/option.{None}
///
/// pub fn tests() {
///   describe("clock.start_timer", [
///     it("Send a delayed message", fn() {
///       // Arrange
///       let frozen = start_frozen(0, None)
///       let inbox = new_subject()
///       let request = Request(inbox, 25, "done")
///       let assert Ok(_) = start_timer(get_clock(frozen), request)
///       let assert Ok(_) = add_time(frozen, 25)
///       // Act
///       let observed = receive(inbox, 0)
///       // Assert
///       observed
///       |> should
///       |> match_equal(Ok("done"))
///       |> require_match("Send a delayed message")
///     }),
///   ])
/// }
/// ```
pub fn start_timer(
  clock: Clock,
  request: Request(message),
) -> Result(Timer, dream_errors.Error(Int)) {
  let Request(subject, delay, message) = request
  case clock {
    Real -> start_native(delay, subject, message)
    Virtual(pid) -> start_simulated(pid, delay, subject, message)
  }
  |> map_error(create_delay_error)
}

/// Return True only if cancellation prevented expiry. Messages already
/// dispatched remain in their destination mailboxes.
///
/// ### Cancel before expiry <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/clock/stop_timer.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/clock.{
///   Request, get_clock, start_frozen, start_timer, stop_timer,
/// }
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/unit.{describe, it}
/// import gleam/erlang/process.{new_subject}
/// import gleam/option.{None}
///
/// pub fn tests() {
///   describe("clock.stop_timer", [
///     it("Cancel before expiry", fn() {
///       // Arrange
///       let frozen = start_frozen(0, None)
///       let request = Request(new_subject(), 5, Nil)
///       let assert Ok(timer) = start_timer(get_clock(frozen), request)
///       // Act
///       let observed = stop_timer(timer)
///       // Assert
///       observed
///       |> should
///       |> match_equal(True)
///       |> require_match("Cancel before expiry")
///     }),
///   ])
/// }
/// ```
pub fn stop_timer(timer: Timer) -> Bool {
  case timer {
    Native(reference) -> stop_native(reference)
    Simulated(pid, key) -> stop_simulated(pid, key)
  }
}

/// List outstanding registrations in delivery order with original delays.
///
/// ### Inspect the original delay <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/clock/get_timers.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/clock.{
///   Registration, Request, add_time, get_clock, get_timers, start_frozen,
///   start_timer,
/// }
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/unit.{describe, it}
/// import gleam/erlang/process.{new_subject, self}
/// import gleam/option.{None}
///
/// pub fn tests() {
///   describe("clock.get_timers", [
///     it("Inspect the original delay", fn() {
///       // Arrange
///       let frozen = start_frozen(20, None)
///       let request = Request(new_subject(), 5, Nil)
///       let assert Ok(timer) = start_timer(get_clock(frozen), request)
///       let assert Ok(_) = add_time(frozen, 3)
///       // Act
///       let observed = get_timers(frozen)
///       // Assert
///       observed
///       |> should
///       |> match_equal([Registration(timer, self(), 5, 25)])
///       |> require_match("Inspect the original delay")
///     }),
///   ])
/// }
/// ```
pub fn get_timers(frozen: Frozen) -> List(Registration) {
  let Frozen(pid) = frozen
  get_pending(pid)
}

/// Move forward by whole milliseconds and return the new reading. Zero
/// releases timers due now. A negative step leaves the clock unchanged.
/// All due messages are sent in deadline order, then registration order,
/// before this returns. Recipients run independently. Wait for a new
/// registration before advancing again if a worker schedules another timer.
///
/// ### Advance from a negative reading <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/clock/add_time.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/clock.{add_time, start_frozen}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/unit.{describe, it}
///
/// import gleam/option.{None}
///
/// pub fn tests() {
///   describe("clock.add_time", [
///     it("Advance from a negative reading", fn() {
///       // Arrange
///       let frozen = start_frozen(-5, None)
///       // Act
///       let observed = add_time(frozen, 10)
///       // Assert
///       observed
///       |> should
///       |> match_equal(Ok(5))
///       |> require_match("Advance from a negative reading")
///     }),
///   ])
/// }
/// ```
pub fn add_time(
  frozen: Frozen,
  milliseconds milliseconds: Int,
) -> Result(Int, dream_errors.Error(Int)) {
  let Frozen(pid) = frozen
  case milliseconds < 0 {
    True -> Error(Invalid("Cannot move a frozen clock backwards", milliseconds))
    False -> Ok(apply_step(pid, milliseconds))
  }
}

fn create_delay_error(delay: Int) -> dream_errors.Error(Int) {
  Invalid("Delay is outside the Erlang timer range in milliseconds", delay)
}

fn stop_native(reference: process.Timer) -> Bool {
  case cancel_timer(reference) {
    Cancelled(_) -> True
    TimerNotFound -> False
  }
}

@external(erlang, "dream_test_clock_ffi", "start")
fn start_process(at_ms: Int, observer: Option(Subject(Registration))) -> Pid

@external(erlang, "dream_test_clock_ffi", "now")
fn get_reading(pid: Pid) -> Int

@external(erlang, "dream_test_clock_ffi", "pending")
fn get_pending(pid: Pid) -> List(Registration)

@external(erlang, "dream_test_clock_ffi", "advance")
fn apply_step(pid: Pid, milliseconds: Int) -> Int

@external(erlang, "dream_test_clock_ffi", "cancel")
fn stop_simulated(pid: Pid, key: #(Int, Int)) -> Bool

@external(erlang, "dream_test_clock_ffi", "schedule")
fn start_simulated(
  pid: Pid,
  delay: Int,
  subject: Subject(message),
  message: message,
) -> Result(Timer, Int)

@external(erlang, "dream_test_clock_ffi", "start_real")
fn start_native(
  delay: Int,
  subject: Subject(message),
  message: message,
) -> Result(Timer, Int)
