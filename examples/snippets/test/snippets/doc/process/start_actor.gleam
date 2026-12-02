import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/process.{call_actor, start_actor}
import dream_test/types.{type AssertionResult}
import gleam/erlang/process.{type Subject, send} as _
import gleam/list.{append}
import gleam/otp/actor.{type Next, continue}

pub type TodoMessage {
  Add(String)
  GetAll(Subject(List(String)))
}

fn handle_todo_message(
  items: List(String),
  message: TodoMessage,
) -> Next(List(String), TodoMessage) {
  case message {
    Add(item) -> continue(append(items, [item]))
    GetAll(reply_to) -> {
      send(reply_to, items)
      continue(items)
    }
  }
}

pub fn todos_keep_insertion_order() -> Result(AssertionResult, String) {
  let todos = start_actor([], handle_todo_message)

  send(todos, Add("Write tests"))
  send(todos, Add("Run tests"))

  call_actor(todos, GetAll, 1000)
  |> should
  |> be_equal(["Write tests", "Run tests"])
  |> or_fail_with("expected items to be preserved in insertion order")
}
