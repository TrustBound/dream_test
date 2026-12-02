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
//// - “wait until ready” polling (`await_ready` / `await_some`) for async systems.
//// - A safe-ish random port helper (`unique_port`) for test servers.
////
//// ## Example
//// Use this inside an `it` block.
////
//// ### Count with a counter actor <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/process/start_counter.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/matchers.{be_equal, or_fail_with, should}
//// import dream_test/process.{get_count, increment, start_counter}
//// import dream_test/types.{type AssertionResult}
////
//// pub fn two_increments_count_two() -> Result(AssertionResult, String) {
////   let counter = start_counter()
////   increment(counter)
////   increment(counter)
////
////   get_count(counter)
////   |> should
////   |> be_equal(2)
////   |> or_fail_with("expected counter to be 2")
//// }
//// ```

import dream_test/timing
import gleam/erlang/process.{type Subject}
import gleam/int
import gleam/otp/actor

/// Messages for the built-in counter actor.
///
/// Most of the time you’ll use the helpers (`increment`, `set_count`, etc), but
/// you can also send the messages directly when it’s convenient.
///
/// ## Example
/// Use this inside an `it` block.
///
/// ### Send messages to the counter <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/process/counter_message.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{be_equal, or_fail_with, should}
/// import dream_test/process.{Increment, SetCount, get_count, start_counter}
/// import dream_test/types.{type AssertionResult}
/// import gleam/erlang/process.{send} as _
///
/// pub fn messages_set_the_count() -> Result(AssertionResult, String) {
///   let counter = start_counter()
///
///   send(counter, Increment)
///   send(counter, SetCount(10))
///
///   get_count(counter)
///   |> should
///   |> be_equal(10)
///   |> or_fail_with("expected counter to be 10 after SetCount")
/// }
/// ```
///
pub type CounterMessage {
  Increment
  Decrement
  SetCount(Int)
  GetCount(Subject(Int))
}

/// Start a counter actor initialized to 0.
///
/// The counter is linked to the calling process. Started in a test, it stops
/// when the test ends.
///
/// ## Returns
///
/// A `Subject(CounterMessage)` you can pass to the other counter helpers (or
/// send messages to directly).
///
/// ## Example
/// Use this inside an `it` block.
///
/// ### Start a counter and increment it <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/process/start_counter.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{be_equal, or_fail_with, should}
/// import dream_test/process.{get_count, increment, start_counter}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn two_increments_count_two() -> Result(AssertionResult, String) {
///   let counter = start_counter()
///   increment(counter)
///   increment(counter)
///
///   get_count(counter)
///   |> should
///   |> be_equal(2)
///   |> or_fail_with("expected counter to be 2")
/// }
/// ```
///
pub fn start_counter() -> Subject(CounterMessage) {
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
/// A `Subject(CounterMessage)` for the started counter.
///
/// ## Example
/// Use this inside an `it` block.
///
/// ### Start a counter at ten <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/process/start_counter_with.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{be_equal, or_fail_with, should}
/// import dream_test/process.{decrement, get_count, start_counter_with}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn decrement_from_ten_gives_nine() -> Result(AssertionResult, String) {
///   let counter = start_counter_with(10)
///   decrement(counter)
///
///   get_count(counter)
///   |> should
///   |> be_equal(9)
///   |> or_fail_with("expected counter to be 9 after decrement")
/// }
/// ```
///
pub fn start_counter_with(initial initial: Int) -> Subject(CounterMessage) {
  let assert Ok(started) =
    actor.new(initial)
    |> actor.on_message(handle_counter_message)
    |> actor.start

  started.data
}

fn handle_counter_message(
  state: Int,
  message: CounterMessage,
) -> actor.Next(Int, CounterMessage) {
  case message {
    Increment -> actor.continue(state + 1)
    Decrement -> actor.continue(state - 1)
    SetCount(value) -> actor.continue(value)
    GetCount(reply_to) -> {
      process.send(reply_to, state)
      actor.continue(state)
    }
  }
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
/// ### Read the count <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/process/get_count.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{be_equal, or_fail_with, should}
/// import dream_test/process.{get_count, increment, start_counter}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn one_increment_counts_one() -> Result(AssertionResult, String) {
///   let counter = start_counter()
///   increment(counter)
///
///   get_count(counter)
///   |> should
///   |> be_equal(1)
///   |> or_fail_with("expected counter to be 1")
/// }
/// ```
///
pub fn get_count(counter counter: Subject(CounterMessage)) -> Int {
  actor.call(counter, waiting: 1000, sending: GetCount)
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
/// ### Increment a counter twice <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/process/start_counter.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{be_equal, or_fail_with, should}
/// import dream_test/process.{get_count, increment, start_counter}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn two_increments_count_two() -> Result(AssertionResult, String) {
///   let counter = start_counter()
///   increment(counter)
///   increment(counter)
///
///   get_count(counter)
///   |> should
///   |> be_equal(2)
///   |> or_fail_with("expected counter to be 2")
/// }
/// ```
///
pub fn increment(counter counter: Subject(CounterMessage)) -> Nil {
  process.send(counter, Increment)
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
/// ### Decrement a counter <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/process/start_counter_with.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{be_equal, or_fail_with, should}
/// import dream_test/process.{decrement, get_count, start_counter_with}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn decrement_from_ten_gives_nine() -> Result(AssertionResult, String) {
///   let counter = start_counter_with(10)
///   decrement(counter)
///
///   get_count(counter)
///   |> should
///   |> be_equal(9)
///   |> or_fail_with("expected counter to be 9 after decrement")
/// }
/// ```
///
pub fn decrement(counter counter: Subject(CounterMessage)) -> Nil {
  process.send(counter, Decrement)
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
/// ### Set the count <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/process/set_count.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{be_equal, or_fail_with, should}
/// import dream_test/process.{get_count, set_count, start_counter}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn set_count_sets_forty_two() -> Result(AssertionResult, String) {
///   let counter = start_counter()
///   set_count(counter, 42)
///
///   get_count(counter)
///   |> should
///   |> be_equal(42)
///   |> or_fail_with("expected counter to be 42 after set_count")
/// }
/// ```
///
pub fn set_count(
  counter counter: Subject(CounterMessage),
  value value: Int,
) -> Nil {
  process.send(counter, SetCount(value))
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
/// ### Make a fixed port selection <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/process/port_selection.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{be_equal, or_fail_with, should}
/// import dream_test/process.{Port}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn port_holds_its_number() -> Result(AssertionResult, String) {
///   Port(1234)
///   |> should
///   |> be_equal(Port(1234))
///   |> or_fail_with("expected PortSelection to be constructible")
/// }
/// ```
///
pub type PortSelection {
  /// Use a specific port number.
  Port(Int)
  /// Pick a random available port in a safe range (10000-60000).
  RandomPort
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
/// ### Get a port in the safe range <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/process/unique_port.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{be_between, or_fail_with, should}
/// import dream_test/process.{unique_port}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn unique_port_is_in_the_safe_range() -> Result(AssertionResult, String) {
///   unique_port()
///   |> should
///   |> be_between(10_000, 60_000)
///   |> or_fail_with("expected unique_port to be within 10k..60k")
/// }
/// ```
///
pub fn unique_port() -> Int {
  let base = 10_000
  let range = 50_000
  base + int.random(range)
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
/// A `Subject(msg)` you can send messages to (or call with `call_actor`).
///
/// ## Example
///
/// ### Start a todo list actor <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/process/start_actor.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{be_equal, or_fail_with, should}
/// import dream_test/process.{call_actor, start_actor}
/// import dream_test/types.{type AssertionResult}
/// import gleam/erlang/process.{type Subject, send} as _
/// import gleam/list.{append}
/// import gleam/otp/actor.{type Next, continue}
///
/// pub type TodoMessage {
///   Add(String)
///   GetAll(Subject(List(String)))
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
///
/// pub fn todos_keep_insertion_order() -> Result(AssertionResult, String) {
///   let todos = start_actor([], handle_todo_message)
///
///   send(todos, Add("Write tests"))
///   send(todos, Add("Run tests"))
///
///   call_actor(todos, GetAll, 1000)
///   |> should
///   |> be_equal(["Write tests", "Run tests"])
///   |> or_fail_with("expected items to be preserved in insertion order")
/// }
/// ```
///
pub fn start_actor(
  initial_state initial_state: state,
  handler handler: fn(state, msg) -> actor.Next(state, msg),
) -> Subject(msg) {
  let assert Ok(started) =
    actor.new(initial_state)
    |> actor.on_message(handler)
    |> actor.start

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
/// ### Call the todo list actor <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/process/start_actor.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{be_equal, or_fail_with, should}
/// import dream_test/process.{call_actor, start_actor}
/// import dream_test/types.{type AssertionResult}
/// import gleam/erlang/process.{type Subject, send} as _
/// import gleam/list.{append}
/// import gleam/otp/actor.{type Next, continue}
///
/// pub type TodoMessage {
///   Add(String)
///   GetAll(Subject(List(String)))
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
///
/// pub fn todos_keep_insertion_order() -> Result(AssertionResult, String) {
///   let todos = start_actor([], handle_todo_message)
///
///   send(todos, Add("Write tests"))
///   send(todos, Add("Run tests"))
///
///   call_actor(todos, GetAll, 1000)
///   |> should
///   |> be_equal(["Write tests", "Run tests"])
///   |> or_fail_with("expected items to be preserved in insertion order")
/// }
/// ```
///
pub fn call_actor(
  subject subject: Subject(msg),
  make_message make_message: fn(Subject(reply)) -> msg,
  timeout_ms timeout_ms: Int,
) -> reply {
  actor.call(subject, waiting: timeout_ms, sending: make_message)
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
/// ### Read the default poll config <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/process/default_poll_config.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{be_equal, or_fail_with, should}
/// import dream_test/process.{PollConfig, default_poll_config}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn default_waits_five_seconds() -> Result(AssertionResult, String) {
///   default_poll_config()
///   |> should
///   |> be_equal(PollConfig(timeout_ms: 5000, interval_ms: 50))
///   |> or_fail_with("expected default_poll_config to be 5000ms/50ms")
/// }
/// ```
///
pub type PollConfig {
  PollConfig(
    /// Maximum time to wait in milliseconds.
    timeout_ms: Int,
    /// How often to check the condition in milliseconds.
    interval_ms: Int,
  )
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
/// ### Read the default poll config <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/process/default_poll_config.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{be_equal, or_fail_with, should}
/// import dream_test/process.{PollConfig, default_poll_config}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn default_waits_five_seconds() -> Result(AssertionResult, String) {
///   default_poll_config()
///   |> should
///   |> be_equal(PollConfig(timeout_ms: 5000, interval_ms: 50))
///   |> or_fail_with("expected default_poll_config to be 5000ms/50ms")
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
/// ### Read the quick poll config <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/process/quick_poll_config.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{be_equal, or_fail_with, should}
/// import dream_test/process.{PollConfig, quick_poll_config}
/// import dream_test/types.{type AssertionResult}
///
/// pub fn quick_waits_one_second() -> Result(AssertionResult, String) {
///   quick_poll_config()
///   |> should
///   |> be_equal(PollConfig(timeout_ms: 1000, interval_ms: 10))
///   |> or_fail_with("expected quick_poll_config to be 1000ms/10ms")
/// }
/// ```
///
pub fn quick_poll_config() -> PollConfig {
  PollConfig(timeout_ms: 1000, interval_ms: 10)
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
/// ### Wait until a check is true <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/process/await_ready.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{be_equal, or_fail_with, should}
/// import dream_test/process.{Ready, await_ready, quick_poll_config}
/// import dream_test/types.{type AssertionResult}
///
/// fn always_true() -> Bool {
///   True
/// }
///
/// pub fn ready_when_check_is_true() -> Result(AssertionResult, String) {
///   await_ready(quick_poll_config(), always_true)
///   |> should
///   |> be_equal(Ready(True))
///   |> or_fail_with("expected await_ready to return Ready(True)")
/// }
/// ```
///
pub fn await_ready(
  config config: PollConfig,
  check check: fn() -> Bool,
) -> PollResult(Bool) {
  poll_until_true(
    timing.now_ms() + config.timeout_ms,
    config.interval_ms,
    check,
  )
}

/// Wait until a function returns Ok.
///
/// Polls the check function at regular intervals until it returns `Ok(value)`
/// or the timeout is reached. The value is returned in `Ready(value)`.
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
/// `Ready(value)` when the check returns `Ok(value)`, otherwise `TimedOut`.
///
/// ## Example
///
/// ### Wait until a check gives Ok <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/doc/process/await_some.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/matchers.{be_equal, or_fail_with, should}
/// import dream_test/process.{Ready, await_some, default_poll_config}
/// import dream_test/types.{type AssertionResult}
///
/// fn always_forty_two() -> Result(Int, Nil) {
///   Ok(42)
/// }
///
/// pub fn ready_with_the_ok_value() -> Result(AssertionResult, String) {
///   await_some(default_poll_config(), always_forty_two)
///   |> should
///   |> be_equal(Ready(42))
///   |> or_fail_with("expected await_some to return Ready(42)")
/// }
/// ```
///
pub fn await_some(
  config config: PollConfig,
  check check: fn() -> Result(a, e),
) -> PollResult(a) {
  poll_until_ok(timing.now_ms() + config.timeout_ms, config.interval_ms, check)
}

/// Check until `check` gives `True` or the monotonic clock reaches
/// `deadline_ms`. The time in `check` counts toward the timeout.
fn poll_until_true(
  deadline_ms: Int,
  interval_ms: Int,
  check: fn() -> Bool,
) -> PollResult(Bool) {
  case timing.now_ms() >= deadline_ms {
    True -> TimedOut
    False -> poll_check_bool(deadline_ms, interval_ms, check)
  }
}

fn poll_check_bool(
  deadline_ms: Int,
  interval_ms: Int,
  check: fn() -> Bool,
) -> PollResult(Bool) {
  case check() {
    True -> Ready(True)
    False -> {
      sleep_before_next_check(deadline_ms, interval_ms)
      poll_until_true(deadline_ms, interval_ms, check)
    }
  }
}

/// Check until `check` gives `Ok` or the monotonic clock reaches
/// `deadline_ms`. The time in `check` counts toward the timeout.
fn poll_until_ok(
  deadline_ms: Int,
  interval_ms: Int,
  check: fn() -> Result(a, e),
) -> PollResult(a) {
  case timing.now_ms() >= deadline_ms {
    True -> TimedOut
    False -> poll_check_result(deadline_ms, interval_ms, check)
  }
}

fn poll_check_result(
  deadline_ms: Int,
  interval_ms: Int,
  check: fn() -> Result(a, e),
) -> PollResult(a) {
  case check() {
    Ok(value) -> Ready(value)
    Error(_) -> {
      sleep_before_next_check(deadline_ms, interval_ms)
      poll_until_ok(deadline_ms, interval_ms, check)
    }
  }
}

/// Sleep for the interval, but not past the deadline.
fn sleep_before_next_check(deadline_ms: Int, interval_ms: Int) -> Nil {
  process.sleep(int.max(0, int.min(interval_ms, deadline_ms - timing.now_ms())))
}
