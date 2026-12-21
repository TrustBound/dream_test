import dream_test/gherkin/steps.{
  type StepContext, type StepRegistry, create_with_setup, format_step_error,
  get_string, given, then, when,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult}
import gleam/result.{map_error, try}

pub type PingState {
  PingState(running: Bool, reply: String)
}

pub fn server_steps() -> StepRegistry(PingState) {
  create_with_setup(setup: start_server, teardown: stop_server)
  |> given("the server is running", step_server_running)
  |> when("I ping the server", step_ping)
  |> then("the reply is {string}", step_reply_is)
}

fn start_server() -> Result(PingState, String) {
  Ok(PingState(running: True, reply: ""))
}

fn stop_server(_server: PingState) -> Result(Nil, String) {
  Ok(Nil)
}

fn step_server_running(
  state: PingState,
  _context: StepContext,
) -> Result(PingState, String) {
  case state.running {
    True -> Ok(state)
    False -> Error("the server is not running")
  }
}

fn step_ping(
  state: PingState,
  _context: StepContext,
) -> Result(PingState, String) {
  Ok(PingState(..state, reply: "pong"))
}

fn step_reply_is(
  state: PingState,
  context: StepContext,
) -> Result(AssertionResult, String) {
  use expected <- try(
    get_string(context.captures, 0) |> map_error(format_step_error),
  )
  state.reply
  |> should
  |> match_equal(expected)
  |> require_match("unexpected reply")
}
