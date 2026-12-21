import dream_test/matchers.{match_equal, require_match, should}
import dream_test/process.{call_actor, format_start_error, start_actor}
import dream_test/types.{type AssertionResult}
import gleam/erlang/process.{type Subject, send} as _
import gleam/list.{append}
import gleam/otp/actor.{type Next, continue}
import gleam/result.{map_error, try}

pub type TodoMessage {
  Add(String)
  GetAll(Subject(List(String)))
}

pub fn todos_keep_insertion_order() -> Result(AssertionResult, String) {
  use todos <- try(
    start_actor([], handle_todo_message) |> map_error(format_start_error),
  )

  send(todos, Add("Write tests"))
  send(todos, Add("Run tests"))

  call_actor(todos, GetAll, 1000)
  |> should
  |> match_equal(["Write tests", "Run tests"])
  |> require_match("expected items to be preserved in insertion order")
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
