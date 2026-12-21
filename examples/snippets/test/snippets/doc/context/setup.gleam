import dream_test/context.{setup}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type AssertionResult}
import dream_test/unit_context.{describe, it}

pub type Server {
  Server(port: Int)
}

pub fn server_suite() -> TestSuite {
  describe("Server", setup(start_server, teardown: stop_server), [
    it("answers a ping", answers_a_ping),
  ])
}

fn start_server() -> Result(Server, String) {
  Ok(Server(port: 8080))
}

fn stop_server(_server: Server) -> Result(Nil, String) {
  Ok(Nil)
}

fn answers_a_ping(server: Server) -> Result(AssertionResult, String) {
  // Act
  let actual_value = server.port

  // Assert
  actual_value
  |> should
  |> match_equal(8080)
  |> require_match("expected the server on port 8080")
}
