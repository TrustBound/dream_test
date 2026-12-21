//// The "Do" example of the allowed process start closure of rule 2 of
//// STANDARDS.md: the closure body is one call to a named function.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/erlang/process.{
  type Pid, type Subject, new_subject, receive, send, spawn_unlinked,
}
import snippets/standards/worker_messages.{
  type WorkerMessage, TestCompleted, caught_message, run_catching,
}

pub fn start_worker(
  result_subject: Subject(WorkerMessage(a)),
  run: fn(input) -> a,
  input: input,
  show_crash_reports: Bool,
) -> Pid {
  spawn_unlinked(fn() {
    run_worker(result_subject, run, input, show_crash_reports)
  })
}

pub fn tests() {
  describe("STANDARDS.md rule 2, Do: one named call in the closure", [
    it("sends the result of the worker", fn() {
      // Arrange
      let result_subject = new_subject()
      start_worker(result_subject, double, 21, True)

      // Act
      let message = receive(result_subject, 1000)

      // Assert
      message
      |> should
      |> match_equal(Ok(TestCompleted(42)))
      |> require_match("the worker should send 42")
    }),
  ])
}

fn run_worker(
  result_subject: Subject(WorkerMessage(a)),
  run: fn(input) -> a,
  input: input,
  show_crash_reports: Bool,
) -> Nil {
  case show_crash_reports {
    True -> send(result_subject, TestCompleted(run(input)))
    False -> send(result_subject, caught_message(run_catching(run, input)))
  }
}

fn double(number: Int) -> Int {
  number * 2
}
