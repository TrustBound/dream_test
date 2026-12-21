import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite, new}
import dream_test/types.{type AssertionResult, ContextFromSetup}
import dream_test/unit_context.{it}

pub type Server {
  Server(port: Int)
}

pub fn server_suite() -> TestSuite {
  new(
    name: "server",
    tags: [],
    tests: [it("answers", answers)],
    context: ContextFromSetup(setup: start_server, teardown: stop_server),
  )
}

fn start_server() -> Result(Server, String) {
  Ok(Server(port: 8080))
}

fn stop_server(_server: Server) -> Result(Nil, String) {
  Ok(Nil)
}

fn answers(server: Server) -> Result(AssertionResult, String) {
  // Act
  let actual_value = server.port

  // Assert
  actual_value
  |> should
  |> match_equal(8080)
  |> require_match("expected the server on port 8080")
}
