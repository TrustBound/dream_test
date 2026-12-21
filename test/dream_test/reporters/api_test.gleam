import dream_test/reporters/bdd.{set_summary_only}
import dream_test/reporters/json
import dream_test/reporters/progress
import dream_test/runner.{
  Output, run, set_progress_reporter, set_results_reporters,
}
import dream_test/types.{AssertionFailed, AssertionFailure, AssertionOk}
import dream_test/unit.{describe, it}
import gleam/erlang/process.{type Subject, send}
import gleam/list.{reverse}
import gleam/option.{None}
import gleam/otp/actor.{type Next, call, continue, on_message, start}
import gleam/string.{concat, contains}

pub type OutputMessage {
  Write(String)
  GetAll(Subject(List(String)))
}

pub fn tests() {
  describe("dream_test reporting", [
    it("progress + results reporters write output and do not crash", fn() {
      // Arrange
      let out = start_out()
      let write = fn(s: String) { send(out, Write(s)) }

      let output = Output(out: write, error: write)

      let _results =
        runner.new([example_suite()])
        |> set_progress_reporter(progress.new())
        |> set_results_reporters([
          bdd.new() |> set_summary_only(),
          json.new(),
        ])
        |> runner.output(output)
        |> run()

      let combined =
        read_out(out)
        |> reverse
        |> concat

      // Act
      let actual_value = contains(combined, "Summary:")

      // Assert
      case actual_value {
        True -> Ok(AssertionOk)
        False ->
          Ok(
            AssertionFailed(AssertionFailure(
              operator: "reporting",
              message: "expected output to include a Summary line",
              payload: None,
            )),
          )
      }
    }),
  ])
}

fn handle_out(
  state: List(String),
  message: OutputMessage,
) -> Next(List(String), OutputMessage) {
  case message {
    Write(line) -> continue([line, ..state])
    GetAll(reply) -> {
      send(reply, state)
      continue(state)
    }
  }
}

fn start_out() -> Subject(OutputMessage) {
  let assert Ok(started) =
    actor.new([])
    |> on_message(handle_out)
    |> start
  started.data
}

fn read_out(out: Subject(OutputMessage)) -> List(String) {
  call(out, waiting: 1000, sending: GetAll)
}

fn example_suite() {
  describe("Example Suite", [
    it("passes", fn() {
      // Act
      let outcome = AssertionOk

      // Assert
      Ok(outcome)
    }),
  ])
}
