import dream_test/context
import dream_test/matchers.{match_equal, match_length, require_match, should}
import dream_test/runner.{new, run, silent}
import dream_test/types.{Passed, get_tests}
import dream_test/unit
import dream_test/unit_context.{before_each, describe, it}
import gleam/erlang/process.{type Subject, new_subject, receive, send}
import gleam/list.{filter}

pub type Context {
  Context(inbox: Subject(String))
}

pub fn suite() {
  describe("Inbox", context.value(Context(inbox: new_subject())), [
    before_each(fn(_context) {
      let inbox = new_subject()
      send(inbox, "welcome")
      Ok(Context(inbox: inbox))
    }),
    it("gets the message that its hook sent", fn(context: Context) {
      // Act
      let actual_value = receive(context.inbox, 100)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok("welcome"))
      |> require_match("expected the message from the before_each hook")
    }),
  ])
}

pub fn tests() {
  unit.describe("Hooks and processes", [
    unit.it("a test and its before_each hook share a process", fn() {
      // Act
      let actual_value =
        new([suite()])
        |> silent()
        |> run()
        |> get_tests
        |> filter(fn(result) { result.status == Passed })

      // Assert
      actual_value
      |> should
      |> match_length(1)
      |> require_match("expected the inbox test to pass")
    }),
  ])
}
