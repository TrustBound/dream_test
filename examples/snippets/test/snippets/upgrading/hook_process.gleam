import dream_test/context
import dream_test/matchers.{be_equal, have_length, or_fail_with, should}
import dream_test/runner.{new, run, silent}
import dream_test/types.{Passed, report_tests}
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
      receive(context.inbox, 100)
      |> should
      |> be_equal(Ok("welcome"))
      |> or_fail_with("expected the message from the before_each hook")
    }),
  ])
}

pub fn tests() {
  unit.describe("Hooks and processes", [
    unit.it("a test and its before_each hook share a process", fn() {
      new([suite()])
      |> silent()
      |> run()
      |> report_tests
      |> filter(fn(result) { result.status == Passed })
      |> should
      |> have_length(1)
      |> or_fail_with("expected the inbox test to pass")
    }),
  ])
}
