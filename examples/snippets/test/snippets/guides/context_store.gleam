import dream_test/context.{setup}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit_context.{before_each, describe, it}
import gleam/dict.{type Dict, get, insert, new}
import gleam/erlang/process.{
  type Subject, call, new_subject, receive, receive_forever, send, spawn,
}

/// A message to the user store: a small process that holds names by id.
pub type Message {
  Put(id: Int, name: String)
  Get(id: Int, reply_to: Subject(Result(String, Nil)))
  Stop
}

/// Starts the store, and gives the subject to send it messages.
pub fn start_store() -> Result(Subject(Message), String) {
  let started = new_subject()
  spawn(fn() { serve(started) })
  case receive(started, 1000) {
    Ok(store) -> Ok(store)
    Error(Nil) -> Error("the store did not start")
  }
}

pub fn stop_store(store: Subject(Message)) -> Result(Nil, String) {
  send(store, Stop)
  Ok(Nil)
}

pub fn tests() {
  describe("User store", setup(start_store, teardown: stop_store), [
    before_each(put_alice),
    it("finds a user by id", fn(store: Subject(Message)) {
      // Act
      let actual_value = call(store, 1000, Get(1, _))

      // Assert
      actual_value
      |> should
      |> match_equal(Ok("Alice"))
      |> require_match("the store should hold Alice as user 1")
    }),
    it("has no user 2", fn(store: Subject(Message)) {
      // Act
      let actual_value = call(store, 1000, Get(2, _))

      // Assert
      actual_value
      |> should
      |> match_equal(Error(Nil))
      |> require_match("the store should not hold user 2")
    }),
  ])
}

fn serve(started: Subject(Subject(Message))) -> Nil {
  let messages = new_subject()
  send(started, messages)
  answer(messages, new())
}

fn answer(messages: Subject(Message), names: Dict(Int, String)) -> Nil {
  case receive_forever(messages) {
    Put(id:, name:) -> answer(messages, insert(names, id, name))
    Get(id:, reply_to:) -> send_name(id, reply_to, messages, names)
    Stop -> Nil
  }
}

fn put_alice(store: Subject(Message)) -> Result(Subject(Message), String) {
  send(store, Put(1, "Alice"))
  Ok(store)
}

fn send_name(
  id: Int,
  reply_to: Subject(Result(String, Nil)),
  messages: Subject(Message),
  names: Dict(Int, String),
) -> Nil {
  send(reply_to, get(names, id))
  answer(messages, names)
}
