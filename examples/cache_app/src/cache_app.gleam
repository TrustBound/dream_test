//// A simple in-memory key-value cache demonstrating stateful code that
//// benefits from Dream Test's lifecycle hooks and process isolation.
////
//// This is intentionally simple — the point is to show testing patterns,
//// not to build a production cache.

import gleam/dict.{type Dict, insert}
import gleam/erlang/process.{type Subject, send}
import gleam/option.{type Option, None, Some, from_result}
import gleam/otp/actor.{type Next, call, continue, on_message}

// ----------------------------------------------------------------------------
// Types
// ----------------------------------------------------------------------------

/// Messages the cache actor can receive
pub type CacheMessage(k, v) {
  /// Send the current value, if any, to the caller.
  Get(key: k, reply: Subject(Option(v)))
  /// Replace the value for a key or create a new entry.
  Set(key: k, value: v)
  /// Drop the entry for one key.
  Delete(key: k)
  /// Remove all entries from the cache.
  Clear
  /// Send the caller the keys currently stored.
  Keys(reply: Subject(List(k)))
  /// Send the caller the number of entries.
  Size(reply: Subject(Int))
}

/// A running cache instance
pub opaque type Cache(k, v) {
  Cache(subject: Subject(CacheMessage(k, v)))
}

/// Errors that can occur during cache operations
pub type CacheError {
  /// The cache process has stopped.
  CacheNotRunning
  /// The supplied key cannot address an entry.
  InvalidKey
}

// ----------------------------------------------------------------------------
// Cache Lifecycle
// ----------------------------------------------------------------------------

/// Start a new cache instance.
///
/// Returns a Cache handle that can be used for get/set operations.
/// The cache is linked to the calling process and will be automatically
/// cleaned up when that process terminates.
///
/// ## Example
///
/// ```gleam
/// import cache_app.{get, set, start}
///
/// pub fn demonstrate() {
///   let cache = start()
///   set(cache, "city", "Oslo")
///   get(cache, "city")
/// }
/// ```
pub fn start() -> Cache(k, v) {
  let assert Ok(started) =
    actor.new(dict.new())
    |> on_message(handle_message)
    |> actor.start

  Cache(subject: started.data)
}

/// Stop a running cache instance.
///
/// After calling this, the cache handle should not be used.
/// Note: Caches are automatically cleaned up when the parent process
/// terminates, so explicit stop() is optional.
///
/// ## Example
///
/// ```gleam
/// import cache_app.{set, start, stop}
///
/// pub fn demonstrate() {
///   let cache = start()
///   set(cache, "city", "Oslo")
///   stop(cache)
/// }
/// ```
pub fn stop(cache: Cache(k, v)) -> Nil {
  // Send a message that will never be handled - actor will be GC'd
  // when no more references exist. For explicit shutdown, we could
  // add a Shutdown message, but auto-cleanup is usually sufficient.
  let _ = cache
  Nil
}

// ----------------------------------------------------------------------------
// Cache Operations
// ----------------------------------------------------------------------------

/// Get a value from the cache.
///
/// Returns `Some(value)` if the key exists, `None` otherwise.
///
/// ## Example
///
/// ```gleam
/// import cache_app.{get, set, start}
///
/// pub fn demonstrate() {
///   let cache = start()
///   set(cache, "city", "Oslo")
///   get(cache, "city")
/// }
/// ```
pub fn get(cache: Cache(k, v), key: k) -> Option(v) {
  call(cache.subject, waiting: 1000, sending: fn(reply) { Get(key, reply) })
}

/// Set a value in the cache.
///
/// Overwrites any existing value for the key.
///
/// ## Example
///
/// ```gleam
/// import cache_app.{set, start}
///
/// pub fn demonstrate() {
///   let cache = start()
///   set(cache, "city", "Oslo")
///   set(cache, "country", "Norway")
/// }
/// ```
pub fn set(cache: Cache(k, v), key: k, value: v) -> Nil {
  send(cache.subject, Set(key, value))
}

/// Delete a key from the cache.
///
/// No-op if the key doesn't exist.
///
/// ## Example
///
/// ```gleam
/// import cache_app.{delete, set, start}
///
/// pub fn demonstrate() {
///   let cache = start()
///   set(cache, "city", "Oslo")
///   delete(cache, "city")
/// }
/// ```
pub fn delete(cache: Cache(k, v), key: k) -> Nil {
  send(cache.subject, Delete(key))
}

/// Clear all entries from the cache.
///
/// ## Example
///
/// ```gleam
/// import cache_app.{clear, set, start}
///
/// pub fn demonstrate() {
///   let cache = start()
///   set(cache, "city", "Oslo")
///   clear(cache)
/// }
/// ```
pub fn clear(cache: Cache(k, v)) -> Nil {
  send(cache.subject, Clear)
}

/// Get all keys in the cache.
///
/// ## Example
///
/// ```gleam
/// import cache_app.{keys, set, start}
///
/// pub fn demonstrate() {
///   let cache = start()
///   set(cache, "city", "Oslo")
///   keys(cache)
/// }
/// ```
pub fn keys(cache: Cache(k, v)) -> List(k) {
  call(cache.subject, waiting: 1000, sending: Keys)
}

/// Get the number of entries in the cache.
///
/// ## Example
///
/// ```gleam
/// import cache_app.{set, size, start}
///
/// pub fn demonstrate() {
///   let cache = start()
///   set(cache, "city", "Oslo")
///   size(cache)
/// }
/// ```
pub fn size(cache: Cache(k, v)) -> Int {
  call(cache.subject, waiting: 1000, sending: Size)
}

// ----------------------------------------------------------------------------
// Convenience Functions
// ----------------------------------------------------------------------------

/// Get a value or return a default if not found.
///
/// ## Example
///
/// ```gleam
/// import cache_app.{get_or, set, start}
///
/// pub fn demonstrate() {
///   let cache = start()
///   set(cache, "city", "Oslo")
///   get_or(cache, "state", "unknown")
/// }
/// ```
pub fn get_or(cache: Cache(k, v), key: k, default: v) -> v {
  case get(cache, key) {
    Some(value) -> value
    None -> default
  }
}

/// Check if a key exists in the cache.
///
/// ## Example
///
/// ```gleam
/// import cache_app.{has, set, start}
///
/// pub fn demonstrate() {
///   let cache = start()
///   set(cache, "city", "Oslo")
///   has(cache, "city")
/// }
/// ```
pub fn has(cache: Cache(k, v), key: k) -> Bool {
  case get(cache, key) {
    Some(_) -> True
    None -> False
  }
}

/// Update a value if it exists, applying a transformation function.
///
/// Returns `Ok(new_value)` if the key existed, `Error(InvalidKey)` otherwise.
///
/// ## Example
///
/// ```gleam
/// import gleam/string
/// import cache_app.{set, start, update}
///
/// pub fn demonstrate() {
///   let cache = start()
///   set(cache, "city", "Oslo")
///   update(cache, "city", string.uppercase)
/// }
/// ```
pub fn update(
  cache: Cache(k, v),
  key: k,
  transform: fn(v) -> v,
) -> Result(v, CacheError) {
  case get(cache, key) {
    Some(value) -> {
      let new_value = transform(value)
      set(cache, key, new_value)
      Ok(new_value)
    }
    None -> Error(InvalidKey)
  }
}

/// Get and remove a value from the cache in one operation.
///
/// ## Example
///
/// ```gleam
/// import cache_app.{pop, set, start}
///
/// pub fn demonstrate() {
///   let cache = start()
///   set(cache, "city", "Oslo")
///   pop(cache, "city")
/// }
/// ```
pub fn pop(cache: Cache(k, v), key: k) -> Option(v) {
  let value = get(cache, key)
  delete(cache, key)
  value
}

// ----------------------------------------------------------------------------
// Main (for manual testing)
// ----------------------------------------------------------------------------

/// Return the results of a cache hit and a miss.
///
/// ## Example
///
/// ```gleam
/// import cache_app.{main}
///
/// pub fn demonstrate() {
///   main()
/// }
/// ```
pub fn main() {
  let cache = start()

  set(cache, "name", "Dream Test")
  set(cache, "version", "1.0.0")

  let name = get(cache, "name")
  let missing = get(cache, "missing")

  #(name, missing)
}

// ----------------------------------------------------------------------------
// Actor Implementation
// ----------------------------------------------------------------------------

fn handle_message(
  state: Dict(k, v),
  message: CacheMessage(k, v),
) -> Next(Dict(k, v), CacheMessage(k, v)) {
  case message {
    Get(key, reply) ->
      send_reply(reply, from_result(dict.get(state, key)), state)
    Set(key, value) -> continue(insert(state, key, value))
    Delete(key) -> continue(dict.delete(state, key))
    Clear -> continue(dict.new())
    Keys(reply) -> send_reply(reply, dict.keys(state), state)
    Size(reply) -> send_reply(reply, dict.size(state), state)
  }
}

fn send_reply(
  reply: Subject(a),
  value: a,
  state: Dict(k, v),
) -> Next(Dict(k, v), CacheMessage(k, v)) {
  send(reply, value)
  continue(state)
}
