//// Process helpers for tests that need actors or async operations.
////
//// When Dream Test runs a test, it runs the test body and its `before_each`
//// and `after_each` hooks in one isolated BEAM process. A process that you
//// start there and *link* to that test process stops when the test ends
//// (pass, fail, timeout, crash): the test process exits with reason
//// `shutdown`, or is killed on a timeout. A process that a `before_all`
//// hook starts links to the setup process of its group instead, and
//// stops when that setup process exits with reason `shutdown` after the
//// last test of the group.
////
//// This module gives you a few “batteries included” patterns:
////
//// - A simple counter actor (`start_counter`) you can use to test stateful code.
//// - A generic actor starter (`start_actor`) + a pipe-friendly call helper (`call_actor`).
//// - “wait until ready” polling (`run_until_ready` / `run_until_some`) for async systems.
//// - A safe-ish random port helper (`unique_port`) for test servers.
////
//// ## Example
//// Use this inside an `it` block.
////
//// ### Count with a counter actor <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/process/start_counter.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/matchers.{match_equal, require_match, should}
//// import dream_test/process.{
////   format_start_error, get_count, increment, start_counter,
//// }
//// import dream_test/types.{type AssertionResult}
//// import gleam/result.{map_error, try}
////
//// pub fn two_increments_count_two() -> Result(AssertionResult, String) {
////   use counter <- try(start_counter() |> map_error(format_start_error))
////   increment(counter)
////   increment(counter)
////
////   get_count(counter)
////   |> should
////   |> match_equal(2)
////   |> require_match("expected counter to be 2")
//// }
//// ```

import dream_test/sandbox.{format_exit_reason}
import dream_test/timing.{now_ms}
import gleam/erlang/process.{type Subject, send, sleep}
import gleam/int.{max, min, random}
import gleam/option.{type Option, None, Some}
import gleam/otp/actor.{
  type Next, type StartError, InitExited, InitFailed, InitTimeout, call,
  continue, new, on_message, start,
}
import gleam/result.{map}

/// Messages for the built-in counter actor.
///
/// Most of the time you’ll use the helpers (`increment`, `set_count`, etc), but
/// you can also send the messages directly when it’s convenient.
///
/// ## Example
/// Use this inside an `it` block.
///
/// ### Send messages to the counter <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/process/counter_message.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{
///   Increment, SetCount, format_start_error, get_count, start_counter,
/// }
/// import dream_test/types.{type AssertionResult}
/// import gleam/erlang/process.{send} as _
/// import gleam/result.{map_error, try}
///
/// pub fn messages_set_the_count() -> Result(AssertionResult, String) {
///   use counter <- try(start_counter() |> map_error(format_start_error))
///
///   send(counter, Increment)
///   send(counter, SetCount(10))
///
///   get_count(counter)
///   |> should
///   |> match_equal(10)
///   |> require_match("expected counter to be 10 after SetCount")
/// }
/// ```
///
pub type CounterMessage {
  /// Add one to the counter.
  Increment
  /// Subtract one from the counter.
  Decrement
  /// Replace the count with the supplied value.
  SetCount(Int)
  /// Send the current count to the supplied subject.
  GetCount(Subject(Int))
}

/// Port selection strategies for test servers.
///
/// When starting test servers, you need to choose a port:
///
/// - `Port(n)` - Use a specific port number
/// - `RandomPort` - Pick a random available port (recommended)
///
/// ## Example
///
/// Use this anywhere you need a port selection value.
///
/// ### Make a fixed port selection <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/process/port_selection.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{Port}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn port_holds_its_number() -> Result(AssertionResult, String) {
///   Port(1234)
///   |> should
///   |> match_equal(Port(1234))
///   |> require_match("expected PortSelection to be constructible")
/// }
/// ```
///
pub type PortSelection {
  /// Use a specific port number.
  Port(Int)
  /// Pick a random available port in a safe range (10000-60000).
  RandomPort
}

// =============================================================================
// Polling / Await Helpers
// =============================================================================

/// Configuration for polling operations.
///
/// Controls how long to wait and how often to check.
///
/// ## Fields
///
/// - `timeout_ms` - Maximum time to wait before giving up, on the monotonic
///   clock. The time that the check takes counts too.
/// - `interval_ms` - How long to wait between two checks. With 0, the check
///   runs again at once, and the timeout still applies.
///
/// ## Example
///
/// ### Read the default poll config <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/process/default_poll_config.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{PollConfig, default_poll_config}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn default_waits_five_seconds() -> Result(AssertionResult, String) {
///   default_poll_config()
///   |> should
///   |> match_equal(PollConfig(timeout_ms: 5000, interval_ms: 50))
///   |> require_match("expected default_poll_config to be 5000ms/50ms")
/// }
/// ```
///
pub type PollConfig {
  /// Limit the total wait and specify the interval between attempts.
  PollConfig(
    /// Maximum time to wait in milliseconds.
    timeout_ms: Int,
    /// How often to check the condition in milliseconds.
    interval_ms: Int,
  )
}

/// Result of a polling operation.
///
/// Either the condition was met (`Ready`) or we gave up (`TimedOut`).
///
/// ## Constructors
///
/// - `Ready(value)`: The condition was met.
/// - `TimedOut`: The timeout elapsed.
///
pub type PollResult(a) {
  /// The condition was met and returned this value.
  Ready(a)
  /// Timed out waiting for the condition.
  TimedOut
}

/// A deadline elapsed before the check succeeded.
pub type PollError(reason) {
  /// None means the deadline was already past before the first attempt.
  DeadlineReached(last_error: Option(reason))
}

/// Start a counter actor initialized to 0.
///
/// The counter is linked to the calling process. Started in a test, it stops
/// when the test ends.
///
/// ## Returns
///
/// `Ok(subject)` for the other counter helpers, or `Error(cause)` with
/// the OTP `StartError` when initialization fails.
///
/// ## Example
/// Use this inside an `it` block.
///
/// ### Start a counter and increment it <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/process/start_counter.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{
///   format_start_error, get_count, increment, start_counter,
/// }
/// import dream_test/types.{type AssertionResult}
/// import gleam/result.{map_error, try}
///
/// pub fn two_increments_count_two() -> Result(AssertionResult, String) {
///   use counter <- try(start_counter() |> map_error(format_start_error))
///   increment(counter)
///   increment(counter)
///
///   get_count(counter)
///   |> should
///   |> match_equal(2)
///   |> require_match("expected counter to be 2")
/// }
/// ```
///
pub fn start_counter() -> Result(Subject(CounterMessage), StartError) {
  start_counter_with(0)
}

/// Start a counter actor with a specific initial value.
///
/// ## Parameters
///
/// - `initial`: The initial count value.
///
/// ## Returns
///
/// `Ok(subject)` for the started counter or `Error(cause)` with the OTP `StartError`.
///
/// ## Example
/// Use this inside an `it` block.
///
/// ### Start a counter at ten <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/process/start_counter_with.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{
///   decrement, format_start_error, get_count, start_counter_with,
/// }
/// import dream_test/types.{type AssertionResult}
/// import gleam/result.{map_error, try}
///
/// pub fn decrement_from_ten_gives_nine() -> Result(AssertionResult, String) {
///   use counter <- try(start_counter_with(10) |> map_error(format_start_error))
///   decrement(counter)
///
///   get_count(counter)
///   |> should
///   |> match_equal(9)
///   |> require_match("expected counter to be 9 after decrement")
/// }
/// ```
///
pub fn start_counter_with(
  initial initial: Int,
) -> Result(Subject(CounterMessage), StartError) {
  use started <- map(
    new(initial)
    |> on_message(handle_counter_message)
    |> start,
  )

  started.data
}

/// Get the current value from a counter.
///
/// This is a synchronous call that blocks until the counter responds.
///
/// ## Parameters
///
/// - `counter`: The counter actor to query.
///
/// ## Returns
///
/// The current counter value.
///
/// ## Example
///
/// Use this inside an `it` block.
///
/// ### Read the count <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/process/get_count.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{
///   format_start_error, get_count, increment, start_counter,
/// }
/// import dream_test/types.{type AssertionResult}
/// import gleam/result.{map_error, try}
///
/// pub fn one_increment_counts_one() -> Result(AssertionResult, String) {
///   use counter <- try(start_counter() |> map_error(format_start_error))
///   increment(counter)
///
///   get_count(counter)
///   |> should
///   |> match_equal(1)
///   |> require_match("expected counter to be 1")
/// }
/// ```
///
pub fn get_count(counter counter: Subject(CounterMessage)) -> Int {
  call(counter, waiting: 1000, sending: GetCount)
}

/// Increment a counter by 1.
///
/// This is an asynchronous send—it returns immediately.
///
/// ## Parameters
///
/// - `counter`: The counter actor to increment.
///
/// ## Returns
///
/// `Nil`. (The message is sent asynchronously.)
///
/// ## Example
///
/// Use this inside an `it` block.
///
/// ### Increment a counter twice <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/process/start_counter.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{
///   format_start_error, get_count, increment, start_counter,
/// }
/// import dream_test/types.{type AssertionResult}
/// import gleam/result.{map_error, try}
///
/// pub fn two_increments_count_two() -> Result(AssertionResult, String) {
///   use counter <- try(start_counter() |> map_error(format_start_error))
///   increment(counter)
///   increment(counter)
///
///   get_count(counter)
///   |> should
///   |> match_equal(2)
///   |> require_match("expected counter to be 2")
/// }
/// ```
///
pub fn increment(counter counter: Subject(CounterMessage)) -> Nil {
  send(counter, Increment)
}

/// Decrement a counter by 1.
///
/// This is an asynchronous send—it returns immediately.
///
/// ## Parameters
///
/// - `counter`: The counter actor to decrement.
///
/// ## Returns
///
/// `Nil`. (The message is sent asynchronously.)
///
/// ## Example
///
/// Use this inside an `it` block.
///
/// ### Decrement a counter <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/process/start_counter_with.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{
///   decrement, format_start_error, get_count, start_counter_with,
/// }
/// import dream_test/types.{type AssertionResult}
/// import gleam/result.{map_error, try}
///
/// pub fn decrement_from_ten_gives_nine() -> Result(AssertionResult, String) {
///   use counter <- try(start_counter_with(10) |> map_error(format_start_error))
///   decrement(counter)
///
///   get_count(counter)
///   |> should
///   |> match_equal(9)
///   |> require_match("expected counter to be 9 after decrement")
/// }
/// ```
///
pub fn decrement(counter counter: Subject(CounterMessage)) -> Nil {
  send(counter, Decrement)
}

/// Set a counter to a specific value.
///
/// This is an asynchronous send—it returns immediately.
///
/// ## Parameters
///
/// - `counter`: The counter actor to set.
/// - `value`: The new value to set.
///
/// ## Returns
///
/// `Nil`. (The message is sent asynchronously.)
///
/// ## Example
///
/// Use this inside an `it` block.
///
/// ### Set the count <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/process/set_count.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{
///   format_start_error, get_count, set_count, start_counter,
/// }
/// import dream_test/types.{type AssertionResult}
/// import gleam/result.{map_error, try}
///
/// pub fn set_count_sets_forty_two() -> Result(AssertionResult, String) {
///   use counter <- try(start_counter() |> map_error(format_start_error))
///   set_count(counter, 42)
///
///   get_count(counter)
///   |> should
///   |> match_equal(42)
///   |> require_match("expected counter to be 42 after set_count")
/// }
/// ```
///
pub fn set_count(
  counter counter: Subject(CounterMessage),
  value value: Int,
) -> Nil {
  send(counter, SetCount(value))
}

/// Generate a unique port number for test servers.
///
/// Returns a random port between 10,000 and 60,000. This range avoids:
/// - Well-known ports (0-1023)
/// - Registered ports commonly used by services (1024-9999)
/// - Ports near the upper limit that some systems reserve
///
/// Using random ports prevents conflicts when running tests in parallel.
///
/// ## Example
///
/// Use this in test setup, before starting a server.
///
/// ### Get a port in the safe range <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/process/unique_port.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_between, require_match, should}
/// import dream_test/process.{unique_port}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn unique_port_is_in_the_safe_range() -> Result(AssertionResult, String) {
///   unique_port()
///   |> should
///   |> match_between(10_000, 60_000)
///   |> require_match("expected unique_port to be within 10k..60k")
/// }
/// ```
///
pub fn unique_port() -> Int {
  let base = 10_000
  let range = 50_000
  base + random(range)
}

/// Start a generic actor with custom state and message handler.
///
/// The actor is linked to the calling process. Started in a test, it stops
/// when the test ends.
///
/// ## Parameters
///
/// - `initial_state` - The actor's starting state
/// - `handler` - Function `fn(state, message) -> actor.Next(state, message)`
///
/// ## Returns
///
/// `Ok(subject)` for messages or `call_actor`, or `Error(cause)` with the OTP `StartError`.
///
/// ## Example
///
/// ### Start a todo list actor <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/process/start_actor.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{call_actor, format_start_error, start_actor}
/// import dream_test/types.{type AssertionResult}
/// import gleam/erlang/process.{type Subject, send} as _
/// import gleam/list.{append}
/// import gleam/otp/actor.{type Next, continue}
/// import gleam/result.{map_error, try}
///
/// pub type TodoMessage {
///   Add(String)
///   GetAll(Subject(List(String)))
/// }
///
/// pub fn todos_keep_insertion_order() -> Result(AssertionResult, String) {
///   use todos <- try(
///     start_actor([], handle_todo_message) |> map_error(format_start_error),
///   )
///
///   send(todos, Add("Write tests"))
///   send(todos, Add("Run tests"))
///
///   call_actor(todos, GetAll, 1000)
///   |> should
///   |> match_equal(["Write tests", "Run tests"])
///   |> require_match("expected items to be preserved in insertion order")
/// }
///
/// fn handle_todo_message(
///   items: List(String),
///   message: TodoMessage,
/// ) -> Next(List(String), TodoMessage) {
///   case message {
///     Add(item) -> continue(append(items, [item]))
///     GetAll(reply_to) -> {
///       send(reply_to, items)
///       continue(items)
///     }
///   }
/// }
/// ```
///
pub fn start_actor(
  initial_state initial_state: state,
  handler handler: fn(state, msg) -> Next(state, msg),
) -> Result(Subject(msg), StartError) {
  use started <- map(
    new(initial_state)
    |> on_message(handler)
    |> start,
  )

  started.data
}

/// Call an actor and wait for a response.
///
/// This is a convenience wrapper around `actor.call` that makes the parameter
/// order more ergonomic for piping.
///
/// ## Parameters
///
/// - `subject` - The actor to call
/// - `make_message` - Function that creates the message given a reply subject
/// - `timeout_ms` - How long to wait for a response
///
/// ## Returns
///
/// The reply value from the actor.
///
/// ## Example
///
/// ### Call the todo list actor <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/process/start_actor.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{call_actor, format_start_error, start_actor}
/// import dream_test/types.{type AssertionResult}
/// import gleam/erlang/process.{type Subject, send} as _
/// import gleam/list.{append}
/// import gleam/otp/actor.{type Next, continue}
/// import gleam/result.{map_error, try}
///
/// pub type TodoMessage {
///   Add(String)
///   GetAll(Subject(List(String)))
/// }
///
/// pub fn todos_keep_insertion_order() -> Result(AssertionResult, String) {
///   use todos <- try(
///     start_actor([], handle_todo_message) |> map_error(format_start_error),
///   )
///
///   send(todos, Add("Write tests"))
///   send(todos, Add("Run tests"))
///
///   call_actor(todos, GetAll, 1000)
///   |> should
///   |> match_equal(["Write tests", "Run tests"])
///   |> require_match("expected items to be preserved in insertion order")
/// }
///
/// fn handle_todo_message(
///   items: List(String),
///   message: TodoMessage,
/// ) -> Next(List(String), TodoMessage) {
///   case message {
///     Add(item) -> continue(append(items, [item]))
///     GetAll(reply_to) -> {
///       send(reply_to, items)
///       continue(items)
///     }
///   }
/// }
/// ```
///
pub fn call_actor(
  subject subject: Subject(msg),
  make_message make_message: fn(Subject(reply)) -> msg,
  timeout_ms timeout_ms: Int,
) -> reply {
  call(subject, waiting: timeout_ms, sending: make_message)
}

/// Default polling configuration.
///
/// - 5 second timeout
/// - Check every 50ms
///
/// Good for operations that might take a few seconds.
///
/// ## Returns
///
/// `PollConfig(timeout_ms: 5000, interval_ms: 50)`.
///
/// ## Example
///
/// ### Read the default poll config <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/process/default_poll_config.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{PollConfig, default_poll_config}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn default_waits_five_seconds() -> Result(AssertionResult, String) {
///   default_poll_config()
///   |> should
///   |> match_equal(PollConfig(timeout_ms: 5000, interval_ms: 50))
///   |> require_match("expected default_poll_config to be 5000ms/50ms")
/// }
/// ```
///
pub fn default_poll_config() -> PollConfig {
  PollConfig(timeout_ms: 5000, interval_ms: 50)
}

/// Quick polling configuration.
///
/// - 1 second timeout
/// - Check every 10ms
///
/// Good for fast local operations like servers starting.
///
/// ## Returns
///
/// `PollConfig(timeout_ms: 1000, interval_ms: 10)`.
///
/// ## Example
///
/// ### Read the quick poll config <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/process/quick_poll_config.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{PollConfig, quick_poll_config}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn quick_waits_one_second() -> Result(AssertionResult, String) {
///   quick_poll_config()
///   |> should
///   |> match_equal(PollConfig(timeout_ms: 1000, interval_ms: 10))
///   |> require_match("expected quick_poll_config to be 1000ms/10ms")
/// }
/// ```
///
pub fn quick_poll_config() -> PollConfig {
  PollConfig(timeout_ms: 1000, interval_ms: 10)
}

/// Wait until a condition returns True.
///
/// Polls the check function at regular intervals until it returns `True`
/// or the timeout is reached.
///
/// ## Use Cases
///
/// - Waiting for a server to start accepting connections
/// - Waiting for a file to appear
/// - Waiting for a service to become healthy
///
/// ## Parameters
///
/// - `config`: Poll timeout + interval.
/// - `check`: A zero-arg function returning `Bool`.
///
/// ## Returns
///
/// `Ready(True)` when the check returns `True`, otherwise `TimedOut`.
///
/// ## Example
///
/// ### Wait until a check is true <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/process/await_ready.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{Ready, quick_poll_config, run_until_ready}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn ready_when_check_is_true() -> Result(AssertionResult, String) {
///   run_until_ready(quick_poll_config(), always_true)
///   |> should
///   |> match_equal(Ready(True))
///   |> require_match("expected await_ready to return Ready(True)")
/// }
///
/// fn always_true() -> Bool {
///   True
/// }
/// ```
///
pub fn run_until_ready(
  config config: PollConfig,
  check check: fn() -> Bool,
) -> PollResult(Bool) {
  run_until_true(now_ms() + config.timeout_ms, config.interval_ms, check)
}

/// Wait until a function returns Ok.
///
/// Polls the check function at regular intervals until it returns `Ok(value)`
/// or the timeout is reached. The last failed check is kept in `DeadlineReached` if time runs out.
///
/// ## Use Cases
///
/// - Waiting for a record to appear in a database
/// - Waiting for an async job to complete
/// - Waiting for a resource to become available
///
/// ## Parameters
///
/// - `config`: Poll timeout + interval.
/// - `check`: A zero-arg function returning `Result(value, error)`.
///
/// ## Returns
///
/// `Ok(value)` on success or `Error(DeadlineReached(last_error))` when time runs out.
///
/// ## Example
///
/// ### Wait until a check gives Ok <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/process/await_some.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{default_poll_config, run_until_some}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn ready_with_the_ok_value() -> Result(AssertionResult, String) {
///   run_until_some(default_poll_config(), always_forty_two)
///   |> should
///   |> match_equal(Ok(42))
///   |> require_match("expected run_until_some to return Ok(42)")
/// }
///
/// fn always_forty_two() -> Result(Int, Nil) {
///   Ok(42)
/// }
/// ```
///
pub fn run_until_some(
  config config: PollConfig,
  check check: fn() -> Result(a, e),
) -> Result(a, PollError(e)) {
  run_until_ok(now_ms() + config.timeout_ms, config.interval_ms, check, None)
}

/// Describe why the test actor failed to start, including an exit from its initializer.
///
/// ## Example
///
/// ### Preserve the cause of a start error <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/errors/start_error_to_error.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_errors.{Timeout}
/// import dream_test/errors.{start_error_to_error}
/// import dream_test/matchers.{match_equal, require_match, should}
/// import dream_test/process.{format_start_error}
/// import dream_test/unit.{describe, it}
/// import gleam/otp/actor.{InitTimeout}
///
/// pub fn tests() {
///   describe("StartError", [
///     it("preserves InitTimeout as the cause", fn() {
///       // Arrange
///       let cause = InitTimeout
///       // Act
///       let mapped = start_error_to_error(cause)
///       // Assert
///       mapped
///       |> should
///       |> match_equal(Timeout(format_start_error(cause), cause))
///       |> require_match("expected Timeout with the original InitTimeout cause")
///     }),
///   ])
/// }
/// ```
pub fn format_start_error(error: StartError) -> String {
  case error {
    InitTimeout -> "Actor initialization timed out"
    InitFailed(message) -> "Actor initialization failed: " <> message
    InitExited(reason) ->
      "Actor initialization exited: " <> format_exit_reason(reason)
  }
}

fn handle_counter_message(
  state: Int,
  message: CounterMessage,
) -> Next(Int, CounterMessage) {
  case message {
    Increment -> continue(state + 1)
    Decrement -> continue(state - 1)
    SetCount(value) -> continue(value)
    GetCount(reply_to) -> send_count(reply_to, state)
  }
}

/// Check until `check` gives `True` or the monotonic clock reaches
/// `deadline_ms`. The time in `check` counts toward the timeout.
fn run_until_true(
  deadline_ms: Int,
  interval_ms: Int,
  check: fn() -> Bool,
) -> PollResult(Bool) {
  case now_ms() >= deadline_ms {
    True -> TimedOut
    False -> run_boolean_check(deadline_ms, interval_ms, check)
  }
}

fn run_boolean_check(
  deadline_ms: Int,
  interval_ms: Int,
  check: fn() -> Bool,
) -> PollResult(Bool) {
  case check() {
    True -> Ready(True)
    False -> {
      run_poll_delay(deadline_ms, interval_ms)
      run_until_true(deadline_ms, interval_ms, check)
    }
  }
}

/// Check until `check` gives `Ok` or the monotonic clock reaches
/// `deadline_ms`. The time in `check` counts toward the timeout.
fn run_until_ok(
  deadline_ms: Int,
  interval_ms: Int,
  check: fn() -> Result(a, e),
  last_error: Option(e),
) -> Result(a, PollError(e)) {
  case now_ms() >= deadline_ms {
    True -> Error(DeadlineReached(last_error))
    False -> run_poll_check(deadline_ms, interval_ms, check)
  }
}

fn run_poll_check(
  deadline_ms: Int,
  interval_ms: Int,
  check: fn() -> Result(a, e),
) -> Result(a, PollError(e)) {
  case check() {
    Ok(value) -> Ok(value)
    Error(reason) -> {
      run_poll_delay(deadline_ms, interval_ms)
      run_until_ok(deadline_ms, interval_ms, check, Some(reason))
    }
  }
}

/// Sleep for the interval, but not past the deadline.
fn run_poll_delay(deadline_ms: Int, interval_ms: Int) -> Nil {
  sleep(max(0, min(interval_ms, deadline_ms - now_ms())))
}

fn send_count(reply_to: Subject(Int), state: Int) -> Next(Int, CounterMessage) {
  send(reply_to, state)
  continue(state)
}
